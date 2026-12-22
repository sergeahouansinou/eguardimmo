import 'package:flutter/foundation.dart';

import '../models/role_groups.dart';
import '../models/role_matrix.dart';
import '../models/team_enums.dart';

enum EditorScope(final String label) {
  all('Tous les biens'),
  selected('Biens choisis'),
}

/// État de l'éditeur de droits (planches 171 et 172) : un niveau par domaine
/// (0 aucun, 1 lecture, 2 modification), groupes dépliés, périmètre.
/// L'éditeur décrit une demande : le serveur n'enregistre ni rôle ni accès
/// personnalisés.
class AccessEditorController(final RoleMatrix matrix, {final MemberRole? base})
    extends ChangeNotifier {
  static const unsupportedAccess =
      'Les accès personnalisés ne sont pas pris en charge par le serveur : '
      'les droits restent ceux du rôle.';
  static const unsupportedScope =
      'Le périmètre « biens sélectionnés » n’est pas appliqué : invitez ce '
      'membre avec « tous les biens ».';

  late final List<RoleGroup> groups = groupDomains(matrix.domains);
  late final Map<String, int> _levels = {
    for (final domain in matrix.domains)
      domain.key: switch (base) {
        final role? => _levelOf(domain, role),
        _ => 0,
      },
  };
  final Set<int> _open = {};
  EditorScope _scope = EditorScope.all;
  String? _error;

  EditorScope get scope => _scope;

  String? get error => _error;

  bool isOpen(int group) => _open.contains(group);

  int levelOf(RoleDomain domain) => _levels[domain.key] ?? 0;

  int get count => _levels.values.where((level) => level > 0).length;

  int groupCount(RoleGroup group) =>
      group.domains.where((domain) => levelOf(domain) > 0).length;

  int baseCount(MemberRole role) => matrix.accessCount(role.wire);

  bool differsFrom(MemberRole role) =>
      matrix.domains.any((domain) => levelOf(domain) != _levelOf(domain, role));

  void open(Iterable<int> groups) {
    _open
      ..clear()
      ..addAll(groups);
    notifyListeners();
  }

  void toggleGroup(int group) {
    if (!_open.remove(group)) _open.add(group);
    notifyListeners();
  }

  void toggleRead(RoleDomain domain) =>
      _set(domain, levelOf(domain) > 0 ? 0 : 1);

  void toggleWrite(RoleDomain domain) =>
      _set(domain, levelOf(domain) > 1 ? 1 : 2);

  void startFrom(MemberRole? role) {
    for (final domain in matrix.domains) {
      _levels[domain.key] = role == null ? 0 : _levelOf(domain, role);
    }
    _error = null;
    notifyListeners();
  }

  void pickScope(EditorScope scope) {
    _scope = scope;
    _error = null;
    notifyListeners();
  }

  void fail(String message) {
    _error = message;
    notifyListeners();
  }

  void _set(RoleDomain domain, int level) {
    _levels[domain.key] = level;
    _error = null;
    notifyListeners();
  }

  static int _levelOf(RoleDomain domain, MemberRole role) =>
      domain.accessOf(role.wire).editorLevel;
}
