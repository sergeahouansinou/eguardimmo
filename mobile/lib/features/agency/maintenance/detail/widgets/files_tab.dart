import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/document_viewer.dart';
import '../../../../../core/media/auth_image.dart';
import '../../../../../core/media/image_viewer.dart';
import '../../../../../core/media/media_paths.dart';
import '../../../../../core/media/media_repository.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../models/intervention_detail.dart';
import '../../../models/intervention_parts.dart';
import '../flows/file_flows.dart';
import '../models/detail_commands.dart';
import 'detail_widgets.dart';

class const FilesTab({
  super.key,
  required final String organization,
  required final InterventionDetail detail,
  required final FileFlows flows,
  required final bool canAct,
  required final bool busy,
}) extends StatelessWidget {
  List<InterventionFile> _of(FileKind kind) => [
    for (final file in detail.files)
      if (file.fileKind == kind) file,
  ];

  @override
  Widget build(BuildContext context) {
    final before = _of(FileKind.photoBefore);
    final after = _of(FileKind.photoAfter);
    final documents = [
      for (final file in detail.files)
        if (file.fileKind != FileKind.photoBefore &&
            file.fileKind != FileKind.photoAfter)
          file,
    ];
    final full = detail.files.length >= FileFlows.maxFiles;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canAct) ...[
          if (full)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSpacing.md),
              child: InlineMessage(
                message: 'Limite atteinte : 30 pièces par intervention.',
                tone: PillTone.warning,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                AppButton(
                  label: 'Photo avant',
                  style: AppButtonStyle.outline,
                  loading: busy,
                  onPressed: full
                      ? null
                      : () => flows.add(
                          context,
                          kind: UploadKind.photoBefore,
                          title: 'Photo avant travaux',
                        ),
                ),
                AppButton(
                  label: 'Photo après',
                  style: AppButtonStyle.outline,
                  loading: busy,
                  onPressed: full
                      ? null
                      : () => flows.add(
                          context,
                          kind: UploadKind.photoAfter,
                          title: 'Photo après travaux',
                        ),
                ),
                AppButton(
                  label: 'Ajouter un rapport',
                  style: AppButtonStyle.outline,
                  loading: busy,
                  onPressed: full
                      ? null
                      : () => flows.add(
                          context,
                          kind: UploadKind.report,
                          title: 'Rapport ou document',
                        ),
                ),
              ],
            ),
          ),
        ],
        _Gallery(
          title: 'Photos avant',
          organization: organization,
          interventionId: detail.id,
          photos: before,
          flows: flows,
          canAct: canAct,
        ),
        _Gallery(
          title: 'Photos après',
          organization: organization,
          interventionId: detail.id,
          photos: after,
          flows: flows,
          canAct: canAct,
        ),
        DetailSection(
          title: 'Documents',
          emptyMessage: 'Aucun document pour le moment.',
          rows: [
            for (final file in documents)
              DetailRow(
                child: _DocumentEntry(
                  organization: organization,
                  interventionId: detail.id,
                  file: file,
                  flows: flows,
                  canAct: canAct,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class const _Gallery({
  required final String title,
  required final String organization,
  required final String interventionId,
  required final List<InterventionFile> photos,
  required final FileFlows flows,
  required final bool canAct,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final repository = context.read<MediaRepository>();
    String path(InterventionFile file) =>
        MediaPaths.interventionFile(organization, interventionId, file.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: title),
        if (photos.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.section),
            child: MutedText('Aucune photo.'),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.section),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < photos.length; i++)
                  _Thumb(
                    file: photos[i],
                    path: path(photos[i]),
                    canAct: canAct,
                    onOpen: () => showImageViewer(
                      context,
                      initialIndex: i,
                      images: [
                        for (final photo in photos)
                          ViewerImage(
                            title: photo.name ?? title,
                            fileName: photo.name,
                            load: () => repository.image(path(photo)),
                          ),
                      ],
                    ),
                    onShare: () => flows.share(
                      context,
                      photos[i],
                      toOwner: !photos[i].visibleToOwner,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class const _Thumb({
  required final InterventionFile file,
  required final String path,
  required final bool canAct,
  required final VoidCallback onOpen,
  required final VoidCallback onShare,
}) extends StatelessWidget {
  static const _size = 96.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: _size,
      height: _size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: AuthImage(
              path: path,
              semanticLabel: file.name ?? 'Photo',
              borderRadius: AppRadius.card,
              cacheWidth: 240,
            ),
          ),
          if (canAct)
            Positioned(
              right: 0,
              bottom: 0,
              child: IconButton.filledTonal(
                tooltip: file.visibleToOwner
                    ? 'Retirer le partage avec le propriétaire'
                    : 'Partager avec le propriétaire',
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                onPressed: onShare,
                icon: Icon(
                  file.visibleToOwner
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class const _DocumentEntry({
  required final String organization,
  required final String interventionId,
  required final InterventionFile file,
  required final FileFlows flows,
  required final bool canAct,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final repository = context.read<MediaRepository>();
    final path = MediaPaths.interventionFile(
      organization,
      interventionId,
      file.id,
    );
    final title = file.name ?? file.fileKind?.label ?? 'Document';
    final details = [
      file.fileKind?.label ?? file.kind,
      ?(file.sizeBytes == null ? null : Formatters.fileSize(file.sizeBytes!)),
      ?(file.createdAt == null
          ? null
          : Formatters.dateLong(file.createdAt!.toLocal())),
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => showDocumentViewer(
            context,
            title: title,
            fileName: file.name,
            load: () => repository.document(path),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Icon(
                  file.isImage
                      ? Icons.image_outlined
                      : Icons.picture_as_pdf_outlined,
                  size: AppSpacing.icon,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      MutedText(details),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (canAct)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: file.visibleToOwner,
            onChanged: (value) => flows.share(context, file, toOwner: value),
            title: const Text('Visible du propriétaire'),
          ),
      ],
    );
  }
}
