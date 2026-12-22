import 'package:flutter/widgets.dart';

import '../models/team_commands.dart';
import '../models/team_enums.dart';
import '../models/team_member.dart';

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
final _emailInText = RegExp(r'[^\s<>"(),;]+@[^\s<>"(),;]+\.[^\s<>"(),;]+');

const nameMax = 60;
const emailMax = 120;
const messageMax = 500;
const alreadyMemberText = 'Cette adresse e-mail est déjà membre ou invitée.';

class const PasteResult(final String message);

/// État d'un formulaire d'invitation (planches 167 et 169) : saisies,
/// validation côté client, erreurs du serveur et « Remplir plus vite ».
class InviteFormController(final Set<String> Function() _knownEmails)
    extends ChangeNotifier {
  final first = TextEditingController();
  final last = TextEditingController();
  final email = TextEditingController();
  final message = TextEditingController();

  MemberRole? _role;
  bool _tried = false;
  Map<String, List<String>> _server = const {};
  String? _express;
  List<Object?>? _snapshot;

  MemberRole? get role => _role;

  bool get tried => _tried;

  String? get expressMessage => _express;

  bool get hasUndo => _snapshot != null;

  String get _mail => email.text.trim().toLowerCase();

  String get fullName => '${first.text.trim()} ${last.text.trim()}'.trim();

  String get initials => [first.text.trim(), last.text.trim()]
      .where((part) => part.isNotEmpty)
      .map((part) => part.substring(0, 1).toUpperCase())
      .join();

  int get missing => [
    email.text.trim().isEmpty,
    first.text.trim().isEmpty,
    last.text.trim().isEmpty,
    _role == null,
  ].where((empty) => empty).length;

  String? get emailError {
    final server = _server['email']?.first;
    if (server != null) return server;
    if (!_tried) return null;
    if (_mail.isEmpty) return 'Champ requis';
    if (_mail.length > emailMax || !_emailPattern.hasMatch(_mail)) {
      return 'Email invalide';
    }
    return _knownEmails().contains(_mail) ? alreadyMemberText : null;
  }

  String? get firstError =>
      _server['first_name']?.first ??
      (_tried && first.text.trim().isEmpty
          ? 'Le prénom est obligatoire.'
          : first.text.trim().length > nameMax
          ? '$nameMax caractères au maximum.'
          : null);

  String? get lastError =>
      _server['last_name']?.first ??
      (_tried && last.text.trim().isEmpty
          ? 'Le nom est obligatoire.'
          : last.text.trim().length > nameMax
          ? '$nameMax caractères au maximum.'
          : null);

  String? get roleError =>
      _server['role']?.first ??
      (_tried && _role == null ? 'Veuillez sélectionner un rôle' : null);

  String? get messageError => _server['message']?.first;

  bool validateIdentity() {
    _tried = true;
    notifyListeners();
    return emailError == null &&
        firstError == null &&
        lastError == null &&
        roleError == null &&
        _mail.isNotEmpty &&
        first.text.trim().isNotEmpty &&
        last.text.trim().isNotEmpty &&
        _role != null;
  }

  bool validate() => validateIdentity() && message.text.length <= messageMax;

  void edited(String field) {
    _server = {
      for (final entry in _server.entries)
        if (entry.key != field) entry.key: entry.value,
    };
    notifyListeners();
  }

  void pickRole(MemberRole role) {
    _role = role;
    edited('role');
  }

  void showServerErrors(Map<String, List<String>> errors) {
    _server = errors;
    notifyListeners();
  }

  void markAlreadyMember() => showServerErrors({
    'email': [alreadyMemberText],
  });

  bool get hasIdentityServerError => _server.keys.any(
    const {'email', 'first_name', 'last_name', 'role'}.contains,
  );

  InviteCommand command() {
    final text = message.text.trim();
    return InviteCommand(
      email: _mail,
      firstName: first.text.trim(),
      lastName: last.text.trim(),
      role: _role!,
      message: text.isEmpty ? null : text,
    );
  }

  void reset() {
    first.clear();
    last.clear();
    email.clear();
    message.clear();
    _role = null;
    _tried = false;
    _server = const {};
    _express = null;
    _snapshot = null;
    notifyListeners();
  }

  PasteResult? pasteFrom(String text) {
    final found = _emailInText.firstMatch(text);
    if (found == null) return null;
    final name = text
        .replaceFirst(found.group(0)!, ' ')
        .replaceAll(RegExp(r'[<>",;()\[\]]'), ' ')
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    _remember();
    email.text = found.group(0)!;
    if (name.isNotEmpty) {
      first.text = name.first;
      last.text = name.skip(1).join(' ');
    }
    return _announce(
      name.isEmpty ? 'E-mail trouvé.' : 'Nom et e-mail trouvés.',
    );
  }

  PasteResult copyAccessOf(TeamMember source) {
    _remember();
    _role = source.role;
    return _announce('Mêmes accès que ${source.fullName}.');
  }

  void undo() {
    final saved = _snapshot;
    if (saved == null) return;
    email.text = saved[0]! as String;
    first.text = saved[1]! as String;
    last.text = saved[2]! as String;
    message.text = saved[3]! as String;
    _role = saved[4] as MemberRole?;
    _snapshot = null;
    _express = null;
    notifyListeners();
  }

  void _remember() =>
      _snapshot ??= [email.text, first.text, last.text, message.text, _role];

  PasteResult _announce(String text) {
    _express = text;
    notifyListeners();
    return PasteResult(text);
  }

  @override
  void dispose() {
    first.dispose();
    last.dispose();
    email.dispose();
    message.dispose();
    super.dispose();
  }
}
