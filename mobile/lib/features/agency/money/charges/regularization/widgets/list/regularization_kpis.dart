import 'package:flutter/material.dart';

import '../../../../../../../core/models/money.dart';
import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_radius.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/widgets/status_pill.dart';

/// Deux chiffres clés dans un seul cadre : à réclamer, à rembourser.
class const RegularizationKpis({
  super.key,
  required final Money toClaim,
  required final Money toRefund,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: AppRadius.card,
        border: Border.all(color: p.border),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Kpi(
                label: 'À réclamer',
                value: toClaim.text,
                tone: PillTone.warning,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: p.border),
            Expanded(
              child: _Kpi(
                label: 'À rembourser',
                value: toRefund.text,
                tone: PillTone.success,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Kpi({
  required final String label,
  required final String value,
  required final PillTone tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg - 2,
        vertical: AppSpacing.md - 2,
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: tone.color(p),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
