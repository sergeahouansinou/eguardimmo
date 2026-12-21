import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/supplier_directory.dart';
import '../models/supplier_profile.dart';

PillTone supplierTone(SupplierStatus status) => switch (status) {
  SupplierStatus.active => PillTone.success,
  SupplierStatus.suspended => PillTone.warning,
  SupplierStatus.archived => PillTone.neutral,
};

class const SupplierRowTile({
  super.key,
  required final SupplierRow row,
  required final DisplayMode mode,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final profile = row.profile;
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: row.name,
        subtitle: [
          profile.status.label,
          if (row.tradeLabel.isNotEmpty) row.tradeLabel,
        ].join(' · '),
        trailing: profile.preferred ? 'Préféré' : null,
        trailingColor: context.palette.link,
        onTap: onTap,
      );
    }
    final theme = Theme.of(context);
    return InfoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(row.name, style: theme.textTheme.labelLarge),
              ),
              if (profile.preferred) ...[
                const SizedBox(width: AppSpacing.sm),
                const StatusPill(label: 'Préféré', tone: PillTone.info),
              ],
            ],
          ),
          Text(
            row.tradeLabel.isEmpty ? 'Aucun métier renseigné' : row.tradeLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xxs,
            children: [
              StatusPill(
                label: profile.status.label,
                tone: supplierTone(profile.status),
              ),
              Text(profile.paymentLabel, style: theme.textTheme.labelMedium),
            ],
          ),
        ],
      ),
    );
  }
}
