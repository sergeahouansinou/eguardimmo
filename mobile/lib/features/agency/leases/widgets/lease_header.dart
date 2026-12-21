import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/lease_detail.dart';
import 'lease_cards.dart';

class const LeaseHeader({
  super.key,
  required final Lease lease,
  required final DateTime today,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final summary = lease.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(summary.tenantNames, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusPill(label: lease.phase.label, tone: lease.phase.tone),
            Text(
              lease.reference,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
            for (final badge in leaseBadges(summary, today))
              StatusPill(label: badge, tone: PillTone.warning),
          ],
        ),
        if (summary.mainUnit case final unit?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              unit.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}
