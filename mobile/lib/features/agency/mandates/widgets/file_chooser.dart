import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/upload_zone.dart';
import '../models/mandate_documents.dart';
import '../viewmodels/mandate_files_viewmodel.dart';
import 'form_fields.dart';

typedef ChosenFile = ({String id, String name});

/// Choix de la pièce d'un mandat : dépôt d'un nouveau fichier (PDF ou image,
/// 10 Mo) ou pièce déjà déposée pour ce mandat dans la bibliothèque.
class const FileChooser({
  super.key,
  required final MandateFilesViewModel files,
  required final ChosenFile? chosen,
  required final ValueChanged<ChosenFile?> onChanged,
  final String title = 'Pièce signée',
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final current = chosen;
    if (current != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.description_outlined, size: AppSpacing.icon),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(current.name, maxLines: 2)),
              TextButton(
                onPressed: () => onChanged(null),
                child: const Text('Changer'),
              ),
            ],
          ),
          FieldError(message: error),
        ],
      );
    }
    return ListenableBuilder(
      listenable: files,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(title, style: theme.textTheme.labelLarge),
          UploadZone(
            title: 'Déposer un fichier',
            hint: 'PDF, JPEG, PNG ou WebP · 10 Mo au maximum',
            icon: Icons.upload_file_outlined,
            busy: files.uploading,
            error: files.uploadError,
            actions: [
              UploadAction(
                label: 'Choisir un fichier',
                icon: Icons.folder_open_outlined,
                onPressed: () async {
                  final uploaded = await files.pickAndUpload();
                  if (uploaded != null) {
                    onChanged((id: uploaded.id, name: uploaded.name));
                  }
                },
              ),
            ],
          ),
          Text(
            'Ou une pièce déjà déposée pour ce mandat',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          SizedBox(
            height: 170,
            child: AsyncBody<List<LibraryFile>>(
              state: files.state,
              onRetry: files.load,
              skeleton: SkeletonKind.compact,
              isEmpty: (items) => items.where((f) => f.readable).isEmpty,
              emptyMessage: 'Aucune pièce déposée pour ce mandat.',
              builder: (context, items) => ListView(
                children: [
                  for (final file in items.where((f) => f.readable))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(file.name, maxLines: 2),
                      subtitle: Text(Formatters.fileSize(file.sizeBytes)),
                      trailing: TextButton(
                        onPressed: () =>
                            onChanged((id: file.fileId, name: file.name)),
                        child: const Text('Choisir'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          FieldError(message: error),
        ],
      ),
    );
  }
}
