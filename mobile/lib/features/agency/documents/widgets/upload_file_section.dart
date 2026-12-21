import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/upload_zone.dart';
import '../models/deposit_models.dart';
import '../models/document_file_rules.dart';

/// Zone de dépôt du fichier : trois façons d'ajouter (appareil photo,
/// photothèque, fichiers), format et taille rappelés, fichier retenu affiché.
class const UploadFileSection({
  super.key,
  required final PickedDocument? file,
  required final String? error,
  required final bool busy,
  required final VoidCallback onCamera,
  required final VoidCallback onGallery,
  required final VoidCallback onFile,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chosen = file;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        UploadZone(
          title: chosen == null ? 'Ajouter le fichier' : 'Changer de fichier',
          hint:
              '${DocumentFormat.accepted} · ${Formatters.fileSize(DocumentFileRules.maxBytes)} au maximum',
          icon: Icons.upload_file_outlined,
          busy: busy,
          error: error,
          actions: [
            UploadAction(
              label: 'Appareil photo',
              icon: Icons.photo_camera_outlined,
              onPressed: onCamera,
            ),
            UploadAction(
              label: 'Photothèque',
              icon: Icons.photo_library_outlined,
              onPressed: onGallery,
            ),
            UploadAction(
              label: 'Fichiers',
              icon: Icons.folder_open_outlined,
              onPressed: onFile,
            ),
          ],
        ),
        if (chosen != null)
          Semantics(
            container: true,
            label: 'Fichier retenu : ${chosen.name}',
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: AppSpacing.icon,
                  color: context.palette.onSuccessSoft,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    chosen.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  Formatters.fileSize(chosen.bytes.length),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
