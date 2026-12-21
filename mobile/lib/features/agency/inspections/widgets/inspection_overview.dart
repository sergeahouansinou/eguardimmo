import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/inspection.dart';
import '../models/inspection_detail.dart';

class const InspectionOverview({
  super.key,
  required final InspectionDetail detail,
  required final bool busy,
  required final VoidCallback onOpenDocument,
  required final VoidCallback onShareDocument,
  required final VoidCallback onEdit,
  required final VoidCallback onPublish,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    final inspection = detail.inspection;
    final row = detail.context;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusPill(
                    label: inspection.isPublished ? 'Publié' : 'Brouillon',
                    tone: inspection.isPublished
                        ? PillTone.success
                        : PillTone.warning,
                  ),
                  StatusPill(
                    label: inspection.signatories.isEmpty
                        ? 'Non signé'
                        : '${inspection.signatories.length} signataire(s)',
                    tone: inspection.signatories.isEmpty
                        ? PillTone.neutral
                        : PillTone.info,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'État des lieux ${inspection.kind == InspectionKind.entry ? 'd’entrée' : 'de sortie'}',
                style: theme.textTheme.titleLarge,
              ),
              if (row != null) ...[
                Text(row.unitLabel, style: muted),
                Text(row.tenantsLabel, style: muted),
                KeyValueRow(label: 'Bail', value: row.leaseReference),
              ] else
                Text('Bail : informations indisponibles', style: muted),
              KeyValueRow(
                label: 'Réalisé le',
                value: Formatters.dateLong(inspection.performedOn),
              ),
              KeyValueRow(
                label: 'Réalisé par',
                value: inspection.performer.label,
              ),
              if (row?.recordedBy case final name?)
                KeyValueRow(label: 'Enregistré par', value: name),
              if (inspection.publishedAt case final published?)
                KeyValueRow(
                  label: 'Publié le',
                  value: Formatters.dateTime(published.toLocal()),
                ),
              if (inspection.kind == InspectionKind.exit)
                KeyValueRow(
                  label: 'Sortie conforme à l’entrée',
                  value: switch (inspection.exitMatchesEntry) {
                    true => 'Oui',
                    false => 'Non, des dégradations sont constatées',
                    null => 'À renseigner avant publication',
                  },
                  tone: switch (inspection.exitMatchesEntry) {
                    true => PillTone.success,
                    false => PillTone.danger,
                    null => PillTone.warning,
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _Signatories(signatories: inspection.signatories),
        const SizedBox(height: AppSpacing.md),
        ActionRow(
          alignment: WrapAlignment.start,
          children: [
            TextButton(
              onPressed: onOpenDocument,
              child: const Text('Ouvrir le PDF'),
            ),
            TextButton(
              onPressed: onShareDocument,
              child: const Text('Partager le PDF'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        if (inspection.isDraft)
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Brouillon', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Le locataire ne voit cet état des lieux qu’après sa publication. Une fois publié, il ne se modifie plus.',
                  style: muted,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppButton(
                      label: 'Modifier',
                      style: AppButtonStyle.outline,
                      onPressed: busy ? null : onEdit,
                    ),
                    AppButton(
                      label: 'Publier au locataire',
                      onPressed: busy ? null : onPublish,
                    ),
                  ],
                ),
              ],
            ),
          )
        else
          Text(
            'Publié : cet état des lieux est figé. Une correction passe par un nouvel enregistrement.',
            style: muted,
          ),
      ],
    );
  }
}

class const _Signatories({required final List<Signatory> signatories})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Signataires déclarés', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          if (signatories.isEmpty)
            Text(
              'Aucun signataire déclaré.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.palette.textMuted,
              ),
            )
          else
            for (final signatory in signatories)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  '${signatory.name} · ${signatory.capacity} · le ${Formatters.dateLong(signatory.date)}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
        ],
      ),
    );
  }
}
