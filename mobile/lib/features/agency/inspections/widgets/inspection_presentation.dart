import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/inspection_row.dart';

extension InspectionRowText on InspectionRow {
  String get publicationLabel => isPublished ? 'Publié' : 'Brouillon';

  PillTone get publicationTone =>
      isPublished ? PillTone.success : PillTone.warning;

  String get title => '${kind.label} · ${Formatters.dateLong(performedOn)}';

  String get signatureLabel => switch (signatoryCount) {
    0 => 'Non signé',
    1 => '1 signataire',
    final count => '$count signataires',
  };
}

class const InspectionCard({
  super.key,
  required final InspectionRow row,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    return InfoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(
                label: row.publicationLabel,
                tone: row.publicationTone,
              ),
              StatusPill(
                label: row.signatureLabel,
                tone: row.isSigned ? PillTone.info : PillTone.neutral,
              ),
              Text(row.leaseReference, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(row.title, style: theme.textTheme.titleMedium),
          Text(row.unitLabel, style: muted),
          Text(row.tenantsLabel, style: muted),
          Text(
            'Réalisé par : ${row.performer.label.toLowerCase()}',
            style: muted,
          ),
        ],
      ),
    );
  }
}
