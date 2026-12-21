import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/services/file_rejected_exception.dart';
import '../../../../../core/services/photo_picker.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/image_header.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../services/document_picker.dart';

enum AttachmentSource(final String label, final IconData icon) {
  camera('Prendre une photo', Icons.photo_camera_outlined),
  gallery('Choisir dans la galerie', Icons.photo_library_outlined),
  document('Choisir un PDF', Icons.picture_as_pdf_outlined),
}

class const PickedAttachment({
  required final Uint8List bytes,
  required final String name,
  required final String mimeType,
}) {}

/// Résultat d'un choix : un fichier, ou le message d'un refus local. Null
/// quand la personne annule.
class const AttachmentResult({
  final PickedAttachment? file,
  final String? error,
}) {}

const unsupportedImage =
    'Format d’image non pris en charge : utilisez JPEG, PNG ou WebP.';

Future<AttachmentSource?> chooseAttachmentSource(
  BuildContext context, {
  required String title,
  required bool documents,
}) => showAppSheet<AttachmentSource>(
  context,
  builder: (sheet) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        header: true,
        child: Text(title, style: Theme.of(sheet).textTheme.titleLarge),
      ),
      const SizedBox(height: AppSpacing.md),
      for (final source in AttachmentSource.values)
        if (documents || source != AttachmentSource.document)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(source.icon),
            title: Text(source.label),
            onTap: () => Navigator.of(sheet).pop(source),
          ),
    ],
  ),
);

Future<AttachmentResult?> pickAttachment(
  BuildContext context,
  AttachmentSource source,
) async {
  final photos = context.read<PhotoPicker>();
  final documents = context.read<DocumentPicker>();
  try {
    if (source == AttachmentSource.document) {
      final picked = await documents.pickPdf();
      if (picked == null) return null;
      return AttachmentResult(
        file: PickedAttachment(
          bytes: picked.bytes,
          name: picked.name,
          mimeType: 'application/pdf',
        ),
      );
    }
    final picked = await photos.pick(
      source == AttachmentSource.camera
          ? PhotoSource.camera
          : PhotoSource.gallery,
    );
    if (picked == null) return null;
    final header = ImageHeaders.parse(picked.bytes);
    if (header == null) return const AttachmentResult(error: unsupportedImage);
    if (picked.bytes.length > DocumentPicker.maxBytes) {
      return const AttachmentResult(error: DocumentPicker.tooLarge);
    }
    return AttachmentResult(
      file: PickedAttachment(
        bytes: picked.bytes,
        name: picked.name,
        mimeType: header.format.mimeType,
      ),
    );
  } on FileRejectedException catch (rejected) {
    return AttachmentResult(error: rejected.message);
  }
}
