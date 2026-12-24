import 'dart:ui';

import '../models/owner_document.dart';
import '../services/owner_papers_service.dart';
import 'paper_downloading_viewmodel.dart';

class OwnerPaperDocumentsViewModel(
  final OwnerPapersService _service,
  final String agencyId, {
  required super.sharer,
  super.logger,
}) extends PaperDownloadingViewModel<List<OwnerDocument>> {
  String _query = '';
  DocumentCategory? _category;

  String get query => _query;

  DocumentCategory? get category => _category;

  List<OwnerDocument> get visible {
    final needle = _query.trim().toLowerCase();
    return [
      for (final document in state.dataOrNull ?? const <OwnerDocument>[])
        if ((_category == null || document.category == _category) &&
            (needle.isEmpty || document.title.toLowerCase().contains(needle)))
          document,
    ];
  }

  void setQuery(String value) {
    _query = value;
    notifySafely();
  }

  void setCategory(DocumentCategory? value) {
    _category = value;
    notifySafely();
  }

  Future<String?> downloadDocument(OwnerDocument document, {Rect? origin}) {
    final type = document.mimeType;
    if (type == null) {
      return Future.value(
        'Ce document ne peut pas être ouvert dans l’application.',
      );
    }
    return download(
      document.id,
      () => _service.documentFile(document.id, type),
      fileName: document.name ?? 'Document-${document.id}',
      mimeType: type,
      origin: origin,
    );
  }

  @override
  Future<List<OwnerDocument>> fetch() => _service.documents(agencyId);
}
