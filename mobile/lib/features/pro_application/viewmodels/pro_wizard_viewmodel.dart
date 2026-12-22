import 'package:flutter/foundation.dart';

import '../../../core/services/api_exception.dart';
import '../../../core/services/app_logger.dart';
import '../models/pro_application.dart';
import '../models/pro_draft.dart';
import '../models/pro_enums.dart';
import '../models/pro_field.dart';
import '../services/pro_application_service.dart';
import '../utils/pro_validation.dart';

/// Assistant « Devenir Pro » (maquette 57) : cinq étapes, validation en ligne
/// au passage de chaque étape, envoi à la dernière. Une demande rejetée est
/// reprise telle quelle pour être corrigée puis renvoyée.
class ProWizardViewModel(
  final ProApplicationService _service, {
  final ProApplication? correcting,
  final String accountName = '',
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const steps = 5;
  static const _fileProblem = 'Ce fichier n’est pas une pièce acceptée.';

  late final ProDraft draft = _initialDraft();
  final Map<ProField, String> _server = {};
  final Map<ProField, String> _local = {};
  int _step = 0;
  bool _tried = false;
  bool _sending = false;
  bool _sent = false;
  String? _failure;
  ProApplication? _result;
  bool _disposed = false;

  int get step => _step;
  bool get isLast => _step == steps - 1;
  bool get sending => _sending;
  bool get sent => _sent;
  String? get failure => _failure;
  ProApplication? get result => _result;
  bool get isCorrection => correcting != null;

  ProDraft _initialDraft() {
    final application = correcting;
    if (application == null) {
      final parts = accountName.trim().split(RegExp(r'\s+'));
      return ProDraft(
        firstName: parts.first,
        lastName: parts.skip(1).join(' '),
      );
    }
    return ProDraft(
      firstName: application.firstName,
      lastName: application.lastName,
      kind: application.kind,
      name: application.name,
      email: application.email,
      sector: application.sector,
      sectorOther: application.sectorOther ?? '',
      siren: application.siren,
      siret: application.siret ?? '',
      phone: application.phone.replaceFirst('+33', ''),
      addressLine: application.addressLine,
      postalCode: application.postalCode,
      city: application.city,
      professionalCardNumber: application.professionalCardNumber ?? '',
      vatRegime: application.vatRegime,
      onRecord: application.documents,
    );
  }

  /// Erreur à afficher sous un champ : celle de l'étape tentée, ou celle du
  /// serveur après un envoi refusé.
  String? errorOf(ProField field) {
    final remote = _server[field];
    if (remote != null) return remote;
    if (!_tried) return _local[field];
    return _problems()[field] ?? _local[field];
  }

  Map<ProField, String> _problems() {
    final problems = <ProField, String>{};
    void add(ProField field, bool bad, String message) {
      if (bad) problems[field] = message;
    }

    add(
      ProField.firstName,
      !ProValidation.nameFilled(draft.firstName),
      ProValidation.nameMissing,
    );
    add(
      ProField.lastName,
      !ProValidation.nameFilled(draft.lastName),
      ProValidation.nameMissing,
    );
    add(
      ProField.identity,
      !draft.has(ProDocument.identity),
      ProValidation.identityMissing,
    );
    add(ProField.name, draft.name.trim().length < 2, ProValidation.agencyName);
    add(
      ProField.email,
      !ProValidation.emailValid(draft.email),
      ProValidation.emailInvalid,
    );
    add(
      ProField.sectorOther,
      draft.sector == ProSector.other && draft.sectorOther.trim().isEmpty,
      ProValidation.sectorMissing,
    );
    final siren = ProValidation.sirenError(draft.siren);
    if (siren != null) problems[ProField.siren] = siren;
    final siret = ProValidation.siretError(draft.siret, draft.siren);
    if (siret != null) problems[ProField.siret] = siret;
    add(
      ProField.phone,
      ProValidation.nationalPhone(draft.phone) == null,
      ProValidation.phoneInvalid,
    );
    add(
      ProField.addressLine,
      draft.addressLine.trim().isEmpty,
      ProValidation.addressMissing,
    );
    add(
      ProField.postalCode,
      !ProValidation.postalCodeValid(draft.postalCode),
      ProValidation.addressMissing,
    );
    add(ProField.city, draft.city.trim().isEmpty, ProValidation.addressMissing);
    add(ProField.logo, !draft.has(ProDocument.logo), ProValidation.logoMissing);
    add(ProField.terms, !draft.accepted, ProValidation.termsMissing);
    return problems;
  }

  Set<ProField> _stepFields(int step) => {
    for (final field in ProField.values)
      if (field.step == step) field,
  };

  bool get stepValid {
    final problems = _problems();
    return !_stepFields(_step).any(problems.containsKey);
  }

  void edit(VoidCallback change, {ProField? field}) {
    change();
    if (field != null) {
      _server.remove(field);
      _local.remove(field);
    }
    _failure = null;
    _notify();
  }

  void setKind(ProKind value) => edit(() => draft.kind = value);

  void setSector(ProSector value) {
    edit(() => draft.sector = value, field: ProField.sectorOther);
  }

  void setVat(VatRegime value) => edit(() => draft.vatRegime = value);

  void setAccepted(bool value) =>
      edit(() => draft.accepted = value, field: ProField.terms);

  /// Retient la pièce choisie ; refuse sur l'appareil ce que le serveur
  /// refuserait (type, taille).
  void attach(ProDocument document, ProFile file) {
    final field = _fieldOf(document);
    final problem = _fileProblemOf(document, file);
    edit(() {
      if (problem == null) draft.files[document] = file;
    }, field: field);
    if (problem != null) {
      _local[field] = problem;
      _notify();
    }
  }

  void detach(ProDocument document) =>
      edit(() => draft.files.remove(document), field: _fieldOf(document));

  String? _fileProblemOf(ProDocument document, ProFile file) {
    final accepted = file.mimeType == 'application/pdf'
        ? document.pdf
        : const {
            'image/jpeg',
            'image/png',
            'image/webp',
          }.contains(file.mimeType);
    if (!accepted) return _fileProblem;
    if (file.bytes.length > document.maxBytes) {
      return 'Ce fichier dépasse ${document.maxLabel}.';
    }
    return null;
  }

  static ProField _fieldOf(ProDocument document) => switch (document) {
    ProDocument.identity => ProField.identity,
    ProDocument.photo => ProField.photo,
    ProDocument.logo => ProField.logo,
    ProDocument.registration => ProField.registration,
  };

  Future<void> next() async {
    if (_sending) return;
    if (!stepValid) {
      _tried = true;
      _notify();
      return;
    }
    if (isLast) {
      await _send();
      return;
    }
    _step++;
    _tried = false;
    _notify();
  }

  void back() {
    if (_step == 0 || _sending) return;
    _step--;
    _tried = false;
    _failure = null;
    _notify();
  }

  Future<void> _send() async {
    _sending = true;
    _failure = null;
    _notify();
    try {
      final previous = correcting;
      _result = previous == null
          ? await _service.submit(draft)
          : await _service.resubmit(previous.id, draft);
      _sent = true;
    } on ApiException catch (error) {
      _refuse(error);
    } on Exception catch (error, stack) {
      _logger.error(
        'Envoi de la demande impossible',
        error: error,
        stack: stack,
      );
      _failure = 'Une erreur est survenue. Réessayez dans un instant.';
    } finally {
      _sending = false;
      _notify();
    }
  }

  void _refuse(ApiException error) {
    _server.clear();
    for (final entry in error.fieldErrors.entries) {
      final field = ProField.fromServerKey(entry.key);
      if (field != null && entry.value.isNotEmpty) {
        _server[field] = entry.value.first;
      }
    }
    if (_server.isEmpty) {
      _failure = error.message;
      return;
    }
    _step = _server.keys
        .map((field) => field.step)
        .reduce((a, b) => a < b ? a : b);
    _tried = false;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
