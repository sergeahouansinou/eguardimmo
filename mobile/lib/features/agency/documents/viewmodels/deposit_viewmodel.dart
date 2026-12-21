import 'package:flutter/material.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/deposit_models.dart';
import '../models/document_file_rules.dart';
import '../models/document_kinds.dart';
import '../models/library_document.dart';
import '../models/subject_option.dart';
import '../services/agency_documents_service.dart';

/// Brouillon d'un dépôt : il survit à un échec (réseau, 422, antivirus) pour
/// que rien ne soit ressaisi. Un seul envoi à la fois.
class DepositViewModel(
  final AgencyDocumentsService _service,
  final String organization, {
  final SubjectOption? initialSubject,
  final AppLogger _logger = const AppLogger(),
}) extends ChangeNotifier {
  static const nameMax = 120;
  static const descriptionMax = 1000;
  static const uncertain =
      'Le dépôt a peut-être abouti : vérifiez la bibliothèque avant de renvoyer le fichier.';

  PickedDocument? _file;
  DocumentFormat? _format;
  String? _fileError;
  LibraryKind _kind = LibraryKind.other;
  late SubjectOption? _subject = initialSubject;
  DateTime? _retentionUntil;
  bool _busy = false;
  bool _disposed = false;
  String? _formError;
  Map<String, List<String>> _fieldErrors = const {};

  PickedDocument? get file => _file;
  DocumentFormat? get format => _format;
  String? get fileError => _fileError;
  LibraryKind get kind => _kind;
  SubjectOption? get subject => _subject;
  DateTime? get retentionUntil => _retentionUntil;
  bool get busy => _busy;
  String? get formError => _formError;
  SubjectType? get requiredSubject => _kind.requiredSubject;

  String? fieldError(Iterable<String> fields) {
    for (final field in fields) {
      final messages = _fieldErrors[field];
      if (messages != null && messages.isNotEmpty) return messages.first;
    }
    return null;
  }

  void attach(PickedDocument picked) {
    final problem = DocumentFileRules.problem(picked.bytes);
    if (problem != null) {
      _file = null;
      _format = null;
      _fileError = problem;
    } else {
      _file = picked;
      _format = DocumentFileRules.formatOf(picked.bytes);
      _fileError = null;
      _clear('file');
    }
    _notify();
  }

  void rejectFile(String message) {
    _file = null;
    _format = null;
    _fileError = message;
    _notify();
  }

  void setKind(LibraryKind kind) {
    _kind = kind;
    final required = kind.requiredSubject;
    if (required != null && _subject?.type != required) _subject = null;
    _clear('kind');
    _notify();
  }

  void setSubject(SubjectOption? subject) {
    _subject = subject;
    _clear('subject_type');
    _clear('subject_id');
    _notify();
  }

  void setRetention(DateTime? date) {
    _retentionUntil = date;
    _clear('retention_until');
    _notify();
  }

  void clearError(String field) {
    if (_fieldErrors.containsKey(field)) {
      _clear(field);
      _notify();
    }
  }

  /// Premier défaut du brouillon, ou null : le serveur revérifie tout.
  String? validate({
    required String name,
    required String description,
    required DateTime today,
  }) {
    if (_file == null) return 'Choisissez le fichier à déposer.';
    final required = _kind.requiredSubject;
    if (required != null && _subject?.type != required) {
      return 'Cette nature impose de choisir ${_article(required)}.';
    }
    if (name.trim().length > nameMax) {
      return 'Le nom ne peut pas dépasser $nameMax caractères.';
    }
    if (description.trim().length > descriptionMax) {
      return 'La description ne peut pas dépasser $descriptionMax caractères.';
    }
    final until = _retentionUntil;
    if (until != null &&
        !DateUtils.dateOnly(until).isAfter(DateUtils.dateOnly(today))) {
      return 'La conservation doit se terminer après aujourd’hui.';
    }
    return null;
  }

  Future<LibraryDocument?> submit({
    required String name,
    required String description,
    required DateTime today,
  }) async {
    if (_busy) return null;
    final problem = validate(
      name: name,
      description: description,
      today: today,
    );
    final file = _file;
    final format = _format;
    if (problem != null || file == null || format == null) {
      _formError = problem;
      _notify();
      return null;
    }
    _busy = true;
    _formError = null;
    _fieldErrors = const {};
    _notify();
    try {
      final created = await _service.deposit(
        organization,
        DepositCommand(
          bytes: file.bytes,
          fileName: DocumentFileRules.nameWithExtension(file.name, format),
          format: format,
          kind: _kind,
          subject: _subject?.subject,
          displayName: name.trim(),
          description: description.trim(),
          retentionUntil: _retentionUntil,
        ),
      );
      return created;
    } on ApiException catch (error) {
      _fieldErrors = error.fieldErrors;
      _formError = _messageFor(error);
      return null;
    } on Exception catch (error, stack) {
      _logger.error('Dépôt impossible', error: error, stack: stack);
      _formError = AsyncViewModel.genericFailure;
      return null;
    } finally {
      _busy = false;
      _notify();
    }
  }

  String _messageFor(ApiException error) {
    if (error.statusCode == 413) {
      return 'Le serveur refuse ce fichier : il est trop volumineux (10 Mo au maximum).';
    }
    final text = ApiErrorText.of(error);
    final status = error.statusCode;
    if (status == null || status >= 500) return '$text $uncertain';
    return text;
  }

  static String _article(SubjectType type) => switch (type) {
    SubjectType.lease => 'un bail',
    SubjectType.mandate => 'un mandat',
    _ => 'un rattachement',
  };

  void _clear(String field) {
    if (_fieldErrors.containsKey(field)) {
      _fieldErrors = {..._fieldErrors}..remove(field);
    }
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
