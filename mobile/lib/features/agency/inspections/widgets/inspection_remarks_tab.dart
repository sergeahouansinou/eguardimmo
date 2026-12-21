import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/remote_photo_tile.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/inspection_remark.dart';

typedef RemarkPhotoLoader = Future<Uint8List> Function(String fileId);

class const InspectionRemarksTab({
  super.key,
  required final List<InspectionRemark> remarks,
  required final bool published,
  required final bool busy,
  required final RemarkPhotoLoader loadPhoto,
  required final void Function(InspectionRemark remark) onAnswer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Une remarque du locataire est une trace : elle ne modifie pas le PDF et ne remplace pas la saisine de la commission de conciliation. L’équipe n’y répond qu’une fois.',
          style: muted,
        ),
        const SizedBox(height: AppSpacing.md),
        if (remarks.isEmpty)
          InfoCard(
            child: Text(
              published ? 'Le locataire n’a fait aucune remarque.' : 'Le locataire ne peut faire de remarque qu’une fois l’état des lieux publié.',
              style: theme.textTheme.bodyMedium,
            ),
          )
        else
          for (final remark in remarks) ...[
            _RemarkCard(
              remark: remark,
              busy: busy,
              loadPhoto: loadPhoto,
              onAnswer: () => onAnswer(remark),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

class const _RemarkCard({
  required final InspectionRemark remark,
  required final bool busy,
  required final RemarkPhotoLoader loadPhoto,
  required final VoidCallback onAnswer,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(
                label: remark.answer?.label ?? 'À traiter',
                tone: switch (remark.answer) {
                  RemarkAnswer.accepted => PillTone.success,
                  RemarkAnswer.refused => PillTone.danger,
                  RemarkAnswer.noted => PillTone.info,
                  null => PillTone.warning,
                },
              ),
              Text(remark.kind.label, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(remark.body, style: theme.textTheme.bodyLarge),
          Text(
            'Reçue le ${Formatters.dateTime(remark.createdAt.toLocal())}',
            style: muted,
          ),
          if (remark.photos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final photo in remark.photos)
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: RemotePhotoTile(
                      load: () => loadPhoto(photo.id),
                      label: 'Photo ${photo.position + 1} de la remarque',
                    ),
                  ),
              ],
            ),
          ],
          if (remark.answerBody case final answer?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Réponse de l’équipe', style: theme.textTheme.titleSmall),
            Text(answer, style: theme.textTheme.bodyMedium),
            if (remark.answeredAt case final at?)
              Text(Formatters.dateTime(at.toLocal()), style: muted),
          ] else ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Répondre',
              style: AppButtonStyle.outline,
              onPressed: busy ? null : onAnswer,
            ),
          ],
        ],
      ),
    );
  }
}
