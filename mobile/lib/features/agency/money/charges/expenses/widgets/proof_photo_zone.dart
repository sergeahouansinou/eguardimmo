import 'package:flutter/material.dart';

import '../../../../../../core/services/photo_picker.dart';
import '../../../../../../core/widgets/upload_zone.dart';

/// Ajout d'un justificatif photographié ou choisi dans la galerie. Un PDF ne
/// se joint pas depuis le mobile : l'application n'a pas de sélecteur de fichier.
class const ProofPhotoZone({
  super.key,
  required final String title,
  required final ValueChanged<PhotoSource> onPick,
  final bool busy = false,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => UploadZone(
    title: title,
    hint: 'Photo de la facture ou du relevé (JPEG, PNG ou WebP).',
    busy: busy,
    error: error,
    actions: [
      UploadAction(
        label: 'Prendre une photo',
        icon: Icons.photo_camera_outlined,
        onPressed: () => onPick(PhotoSource.camera),
      ),
      UploadAction(
        label: 'Choisir une image',
        icon: Icons.photo_library_outlined,
        onPressed: () => onPick(PhotoSource.gallery),
      ),
    ],
  );
}
