import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/api_exception.dart';
import '../../../../core/services/attachment_picker.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../kit/kit_overlays.dart';
import '../../kit/kit_style.dart';

enum _Source() {
  camera,
  gallery,
  file,
}

/// Feuille « photo, galerie, fichier » : renvoie le fichier choisi ou null.
Future<PickedAttachment?> pickTenantFile(
  BuildContext context, {
  required String title,
  String cameraLabel = 'Prendre une photo',
  String galleryLabel = 'Choisir depuis la galerie',
  String fileLabel = 'Choisir un fichier (PDF, image)',
}) async {
  final photos = context.read<PhotoPicker>();
  final files = context.read<AttachmentPicker>();
  final source = await showKitSheet<_Source>(
    context,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KitSheetTitle(title),
        KitSheetOption(
          label: cameraLabel,
          icon: KitIcons.camera,
          onTap: () => Navigator.of(sheet).pop(_Source.camera),
        ),
        KitSheetOption(
          label: galleryLabel,
          icon: KitIcons.gallery,
          onTap: () => Navigator.of(sheet).pop(_Source.gallery),
        ),
        KitSheetOption(
          label: fileLabel,
          icon: KitIcons.file,
          onTap: () => Navigator.of(sheet).pop(_Source.file),
        ),
        KitSheetOption(
          label: 'Annuler',
          icon: KitIcons.close,
          color: KitColors.text2,
          onTap: () => Navigator.of(sheet).pop(),
        ),
      ],
    ),
  );
  if (source == null || !context.mounted) return null;
  try {
    if (source == _Source.file) {
      final picked = await files.pick();
      return picked.firstOrNull;
    }
    final photo = await photos.pick(
      source == _Source.camera ? PhotoSource.camera : PhotoSource.gallery,
    );
    return photo == null
        ? null
        : (bytes: photo.bytes, name: photo.name, mimeType: 'image/jpeg');
  } on ApiException catch (error) {
    if (context.mounted) {
      showKitToast(context, ApiErrorText.of(error), warning: true);
    }
  } on Exception {
    if (context.mounted) {
      showKitToast(
        context,
        'Le fichier n’a pas pu être récupéré. Vérifiez les autorisations de l’appareil.',
        warning: true,
      );
    }
  }
  return null;
}
