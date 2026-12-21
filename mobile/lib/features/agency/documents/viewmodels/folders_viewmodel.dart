import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/documents_overview.dart';
import '../models/folder_models.dart';
import '../models/library_document.dart';
import '../services/agency_documents_service.dart';

/// Dossiers : les documents actifs regroupés par rattachement. Les libellés
/// viennent du registre ; sans eux, le dossier reste ouvrable et le manque
/// est signalé.
class FoldersViewModel(
  final AgencyDocumentsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<FoldersData> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<FoldersData> fetch() async {
    DocumentsOverview? overview;
    try {
      overview = await _service.overview(organization);
    } on ApiException {
      overview = null;
    }
    return group(await _service.activeDocuments(organization), overview);
  }

  static FoldersData group(LibrarySweep sweep, DocumentsOverview? overview) {
    final byKey = <String, List<LibraryDocument>>{};
    var unattached = 0;
    for (final document in sweep.items) {
      final subject = document.subject;
      if (subject == null) {
        unattached++;
      } else {
        (byKey[subject.key] ??= []).add(document);
      }
    }
    return FoldersData(
      groups: [
        for (final documents in byKey.values)
          FolderGroup(
            subject: documents.first.subject!,
            label: overview?.labelOf(documents.first.subject),
            count: documents.length,
            lastFiledAt: documents
                .map((d) => d.createdAt)
                .reduce((a, b) => a.isAfter(b) ? a : b),
          ),
      ],
      unattached: unattached,
      total: sweep.items.length,
      truncated: sweep.truncated,
      labelsAvailable: overview != null,
    );
  }
}
