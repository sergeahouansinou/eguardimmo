import 'package:flutter/foundation.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/attachment.dart';
import '../models/certificate.dart';
import '../models/certificate_draft.dart';
import '../models/certificate_type.dart';
import '../models/stored_file.dart';
import '../models/subject_option.dart';
import '../services/compliance_service.dart';
import 'certificate_form_rules.dart';

enum FormStage(final String label) {
  idle(''),
  uploading('Envoi du justificatif…'),
  saving('Enregistrement…'),
}

/// Création ou renouvellement d'une pièce. Le justificatif est envoyé d'abord ;
/// tant qu'il n'est pas remplacé, un nouvel essai réutilise le fichier déjà
/// envoyé au lieu de le renvoyer. Le serveur reste juge de chaque champ : ses
/// erreurs 422 s'affichent sous le champ concerné.
class CertificateFormViewModel(
  final ComplianceService _service,
  final String organization,
  final List<CertificateType> types,
  final DateTime today, {
  final Certificate? renewing,
  final SubjectOption? subject,
  final SubjectOption? issuer,
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const uncertainCreation =
      'La connexion a été coupée pendant l’enregistrement : la pièce a peut-être '
      'été créée. Consultez la liste avant de réessayer.';

  late SubjectOption? _subject = subject;
  late CertificateType? _type = switch (renewing) {
    final piece? => types.where((t) => t.id == piece.type.id).firstOrNull,
    null => null,
  };
  late SubjectOption? _issuer = issuer;
  late String _reference = renewing?.reference ?? '';
  late DateTime _issuedOn = DateTime(today.year, today.month, today.day);
  DateTime? _expiresOn;
  late final Map<String, String> _raw = {
    for (final entry in (renewing?.values ?? const <String, Object?>{}).entries)
      if (entry.value != null) entry.key: '${entry.value}',
  };
  Attachment? _attachment;
  StoredFile? _uploaded;
  Attachment? _uploadedFrom;
  FormStage _stage = FormStage.idle;
  String? _formError;
  Map<String, String> _errors = const {};
  bool _disposed = false;

  bool get isRenewal => renewing != null;
  SubjectOption? get currentSubject => _subject;
  CertificateType? get type => _type;
  SubjectOption? get currentIssuer => _issuer;
  String get reference => _reference;
  DateTime get issuedOn => _issuedOn;
  DateTime? get expiresOn => _expiresOn;
  Attachment? get attachment => _attachment;
  FormStage get stage => _stage;
  bool get busy => _stage != FormStage.idle;
  String? get formError => _formError;
  Map<String, String> get fieldErrors => _errors;
  String? valueOf(String key) => _raw[key];
  String? errorOf(String field) => _errors[field];

  void selectSubject(SubjectOption? value) =>
      _edit(() => _subject = value, 'subject');

  void selectType(CertificateType? value) => _edit(() {
    _type = value;
    _raw.clear();
  }, 'type');

  void selectIssuer(SubjectOption? value) =>
      _edit(() => _issuer = value, 'issuer_party_id');

  void setReference(String value) =>
      _edit(() => _reference = value, 'reference');

  void setIssuedOn(DateTime value) =>
      _edit(() => _issuedOn = value, 'issued_on');

  void setExpiresOn(DateTime? value) =>
      _edit(() => _expiresOn = value, 'expires_on');

  void setValue(String key, String? value) => _edit(() {
    if (value == null || value.isEmpty) {
      _raw.remove(key);
    } else {
      _raw[key] = value;
    }
  }, 'values.$key');

  void attach(Attachment? value) => _edit(() => _attachment = value, 'file');

  void _edit(void Function() change, String field) {
    if (busy) return;
    change();
    if (_errors.containsKey(field) || _formError != null) {
      _errors = {..._errors}..remove(field);
      _formError = null;
    }
    _notify();
  }

  /// Renvoie la pièce enregistrée, ou null (erreurs dans [fieldErrors] et [formError]).
  Future<Certificate?> submit() async {
    if (busy) return null;
    final rules = CertificateFormRules(
      isRenewal: isRenewal,
      type: _type,
      subject: _subject,
      reference: _reference,
      issuedOn: _issuedOn,
      expiresOn: _expiresOn,
      raw: _raw,
      hasAttachment: _attachment != null,
    );
    final problems = rules.validate();
    if (problems.isNotEmpty) {
      _errors = problems;
      _formError = 'Corrigez les champs signalés.';
      _notify();
      return null;
    }
    _errors = const {};
    _formError = null;
    _stage = FormStage.uploading;
    _notify();
    try {
      final stored = await _ensureUploaded();
      _stage = FormStage.saving;
      _notify();
      final draft = CertificateDraft(
        issuedOn: _issuedOn,
        subject: _subject?.subject,
        typeId: _type?.id,
        reference: _reference.trim(),
        issuerPartyId: _issuer?.subject.id,
        expiresOn: _expiresOn,
        values: rules.typedValues(),
        storedFileId: stored?.id,
      );
      final previous = renewing;
      return previous == null
          ? await _service.create(organization, draft)
          : await _service.renew(organization, previous.id, draft);
    } on ApiException catch (error) {
      _reject(error);
      return null;
    } on Exception catch (error) {
      _logger.error('Enregistrement de pièce impossible', error: error);
      _formError = AsyncViewModel.genericFailure;
      return null;
    } finally {
      _stage = FormStage.idle;
      _notify();
    }
  }

  Future<StoredFile?> _ensureUploaded() async {
    final current = _attachment;
    if (current == null) return null;
    if (_uploaded != null && identical(_uploadedFrom, current)) {
      return _uploaded;
    }
    _uploaded = null;
    final stored = await _service.upload(organization, current);
    _uploaded = stored;
    _uploadedFrom = current;
    return stored;
  }

  void _reject(ApiException error) {
    final mapped = <String, String>{};
    final unmatched = <String>[];
    for (final entry in error.fieldErrors.entries) {
      final field = _fieldOf(entry.key);
      final message = entry.value.isEmpty ? error.message : entry.value.first;
      if (field == null) {
        unmatched.add(message);
      } else {
        mapped[field] = message;
      }
    }
    _errors = mapped;
    _formError = switch ((mapped.isNotEmpty, unmatched)) {
      (true, []) => 'Corrigez les champs signalés.',
      (_, [final first, ...]) => first,
      _ when error.isNetwork && !isRenewal && _stage == FormStage.saving =>
        uncertainCreation,
      _ => ApiErrorText.of(error),
    };
  }

  static String? _fieldOf(String key) => switch (key) {
    'reference' || 'issued_on' || 'expires_on' || 'issuer_party_id' => key,
    'certificate_type_term_id' => 'type',
    'subject_type' || 'subject_id' => 'subject',
    'stored_file_id' || 'file' => 'file',
    _ when key.startsWith('values.') => key,
    _ => null,
  };

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
