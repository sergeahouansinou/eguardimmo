import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/lease_enums.dart';
import '../models/lease_summary.dart';

String leasePeriod(LeaseSummary lease) => lease.endDate == null
    ? 'Depuis le ${Formatters.dateLong(lease.startsOn)}'
    : 'Du ${Formatters.dateLong(lease.startsOn)} au ${Formatters.dateLong(lease.endDate!)}';

List<String> leaseBadges(LeaseSummary lease, DateTime today) => [
  if (lease.isArchived) 'Archivé',
  if (lease.phase == LeasePhase.notice) 'Préavis en cours',
  if (lease.endsSoon(today)) 'Échéance sous 90 jours',
];

class const LeaseRow({
  super.key,
  required final LeaseSummary lease,
  required final DisplayMode mode,
  required final DateTime today,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final badges = leaseBadges(lease, today);
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: lease.tenantNames,
        subtitle: [lease.reference, ?lease.mainUnit?.label].join(' · '),
        trailing: lease.phase.label,
        trailingColor: lease.phase.tone.color(context.palette),
        onTap: onTap,
      );
    }
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    return InfoCard(
      onTap: onTap,
      semanticLabel: '${lease.tenantNames}, ${lease.phase.label}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(label: lease.phase.label, tone: lease.phase.tone),
              Text(lease.reference, style: theme.textTheme.bodySmall),
              for (final badge in badges)
                StatusPill(label: badge, tone: PillTone.warning),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(lease.tenantNames, style: theme.textTheme.titleMedium),
          if (lease.mainUnit case final unit?) Text(unit.label, style: muted),
          Text(leasePeriod(lease), style: muted),
        ],
      ),
    );
  }
}
