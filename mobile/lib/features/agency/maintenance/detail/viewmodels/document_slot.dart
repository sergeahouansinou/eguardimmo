import 'package:flutter/foundation.dart';

import '../../../../../core/services/file_rejected_exception.dart';
import '../models/detail_commands.dart';
import '../services/document_picker.dart';
import '../services/intervention_work_service.dart';

/// PDF d'un devis ou d'une facture : choisi sur l'appareil, déposé une seule
/// fois sur l'intervention. Le dépôt n'est pas idempotent : l'identifiant
/// obtenu est gardé tant que le PDF ne change pas, un nouvel essai après un
/// refus du serveur ne dépose donc pas de doublon.
class DocumentSlot(
  final InterventionWorkService _service,
  final String _organization,
  final String _interventionId,
  final UploadKind _kind,
  final DocumentPicker _picker,
) extends ChangeNotifier {
  PickedDocument? _document;
  String? _fileId;
  String? _existingName;
  String? _error;

  String? get name => _document?.name;

  String? get error => _error;

  bool get hasDocument => _fileId != null || _document != null;

  void useExisting(String fileId, String name) {
    _fileId = fileId;
    _document = null;
    _existingName = name;
  }

  String? get label => name ?? _existingName;

  Future<void> pick() async {
    try {
      final picked = await _picker.pickPdf();
      if (picked == null) return;
      _document = picked;
      _fileId = null;
      _existingName = null;
      _error = null;
    } on FileRejectedException catch (rejected) {
      _error = rejected.message;
    }
    notifyListeners();
  }

  /// Dépose le PDF s'il ne l'est pas encore et renvoie l'identifiant à citer.
  Future<String> ensureUploaded() async {
    final known = _fileId;
    if (known != null) return known;
    final document = _document;
    if (document == null) {
      throw StateError(
        'Aucun document à déposer : valider le formulaire avant.',
      );
    }
    final file = await _service.upload(
      _organization,
      _interventionId,
      bytes: document.bytes,
      fileName: document.name,
      mimeType: 'application/pdf',
      kind: _kind,
    );
    _fileId = file.id;
    return file.id;
  }

  void consumed() {
    _document = null;
    _fileId = null;
    _existingName = null;
    notifyListeners();
  }
}
