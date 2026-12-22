import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/media/media_repository.dart';
import '../../../../../core/services/file_sharer.dart';
import '../../../../../core/services/phone_launcher.dart';
import '../../../../../core/services/url_opener.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../documents/models/library_document.dart';
import '../../../kit/kit_overlays.dart';

/// Ouvertures partagées par la fiche et l'écran des quittances : appel,
/// message, lecture et téléchargement d'un fichier de l'agence.
abstract final class TenantActions() {
  static Future<void> call(BuildContext context, String phone) async {
    final opened = await const PhoneLauncher().call(phone);
    if (!opened && context.mounted) {
      showKitToast(context, 'Impossible de lancer l’appel.', warning: true);
    }
  }

  static Future<void> mail(BuildContext context, String email) async {
    final opened = await const UrlOpener().open(
      Uri(scheme: 'mailto', path: email),
    );
    if (!opened && context.mounted) {
      showKitToast(
        context,
        'Aucune application de messagerie disponible.',
        warning: true,
      );
    }
  }

  static Future<void> view(
    BuildContext context,
    LibraryDocument document,
    String path,
  ) {
    final media = context.read<MediaRepository>();
    return showDocumentViewer(
      context,
      title: document.file.name,
      fileName: document.file.name,
      load: () => media.document(path),
    );
  }

  static Future<void> download(
    BuildContext context,
    LibraryDocument document,
    String path,
  ) async {
    final media = context.read<MediaRepository>();
    final sharer = context.read<FileSharer>();
    try {
      final file = await media.document(path);
      await sharer.share(
        file.bytes,
        fileName: document.file.name,
        mimeType: file.contentType,
      );
    } on Exception {
      if (context.mounted) {
        showKitToast(
          context,
          'Le téléchargement n’a pas abouti. Réessayez dans un instant.',
          warning: true,
        );
      }
    }
  }

  static void report(BuildContext context, WriteResult result, String success) {
    switch (result) {
      case WriteDone():
        showKitToast(context, success);
      case WriteRefused(:final message):
        showKitToast(context, message, warning: true);
      case WriteIgnored():
        break;
    }
  }
}
