import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/documents/document_viewer.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/file_sharer.dart';
import '../../../../core/utils/api_error_text.dart';
import '../services/agency_inspections_service.dart';

/// Lecture et partage du PDF d'un état des lieux. Le document est lu avec le
/// jeton, jamais mis en cache sur disque ; la copie partagée est effacée par
/// la feuille de partage dès sa fermeture.
class const InspectionDocuments({
  required final AgencyInspectionsService service,
  required final String organization,
  required final String id,
  required final String title,
}) {
  static const fileName = 'etat-des-lieux.pdf';

  Future<void> open(BuildContext context) => showDocumentViewer(
    context,
    title: title,
    fileName: fileName,
    load: () => service.document(organization, id),
  );

  /// Renvoie un message d'échec, ou null quand la feuille de partage s'est ouverte.
  Future<String?> share(BuildContext context) async {
    final sharer = context.read<FileSharer>();
    try {
      final file = await service.document(organization, id);
      await sharer.share(
        file.bytes,
        fileName: fileName,
        mimeType: file.contentType,
      );
      return null;
    } on ApiException catch (failure) {
      return ApiErrorText.of(failure);
    } on FileRejectedException catch (failure) {
      return failure.message;
    } on Exception catch (failure, stack) {
      const AppLogger().error(
        'Partage du PDF impossible',
        error: failure,
        stack: stack,
      );
      return 'Le PDF n’a pas pu être partagé. Réessayez.';
    }
  }
}
