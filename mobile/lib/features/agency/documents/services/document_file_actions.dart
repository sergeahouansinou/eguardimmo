import '../../../../core/media/media_repository.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/library_document.dart';
import 'agency_documents_service.dart';

/// Remise d'un fichier de la bibliothèque à la feuille de partage du système.
/// Le fichier est lu par le client authentifié (HTTPS, taille et type
/// contrôlés), jamais par une adresse ouverte ailleurs.
class const DocumentFileActions({
  required final MediaRepository media,
  required final FileSharer sharer,
  required final String organization,
}) {
  /// Renvoie le message d'échec, ou `null` quand la feuille de partage a été
  /// présentée.
  Future<String?> share(DocumentFile file) async {
    try {
      final downloaded = await media.document(
        AgencyDocumentsService.downloadPath(organization, file.id),
      );
      await sharer.share(
        downloaded.bytes,
        fileName: file.name,
        mimeType: downloaded.contentType,
      );
      return null;
    } on FileRejectedException catch (error) {
      return error.message;
    } on ApiException catch (error) {
      return ApiErrorText.of(error);
    } on Exception {
      return AsyncViewModel.genericFailure;
    }
  }
}
