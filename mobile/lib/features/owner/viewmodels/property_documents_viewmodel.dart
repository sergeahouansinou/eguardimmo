import 'dart:ui';

import '../models/owner_document.dart';
import '../services/owner_papers_service.dart';
import 'paper_downloading_viewmodel.dart';

/// Les pièces du mandat qui couvre le bien (l'API les rattache au mandat,
/// jamais au lot).
class PropertyDocumentsViewModel(
  final OwnerPapersService _service,
  final String agencyId,
  final String mandateReference, {
  required super.sharer,
  super.logger,
}) extends PaperDownloadingViewModel<List<OwnerDocument>> {
  @override
  Future<List<OwnerDocument>> fetch() async => [
    for (final document in await _service.documents(agencyId))
      if (document.mandateReference == mandateReference) document,
  ];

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
}
