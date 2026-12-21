import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/analytics_models.dart';
import 'analytics_format.dart';

/// Jauge d'occupation en trois tranches proportionnelles au nombre de lots.
class const OccupancyGauge({
  super.key,
  required final AnalyticsOccupancy occupancy,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final rate = occupancy.rateBp;
    final slices = [
      (occupancy.occupied, p.onSuccessSoft, 'Occupés'),
      (occupancy.notice, p.onWarningSoft, 'En préavis'),
      (occupancy.vacant, p.onDangerSoft, 'Vacants'),
    ];
    if (occupancy.units == 0) {
      return Text(
        'Aucun lot sous mandat sur cette période.',
        style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
      );
    }
    return Semantics(
      container: true,
      label:
          'Occupation : ${occupancy.occupied} occupés, ${occupancy.notice} en préavis, ${occupancy.vacant} vacants sur ${occupancy.units} lots',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  rate == null ? '—' : AnalyticsFormat.percent(rate),
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'des ${AnalyticsFormat.lots(occupancy.units)} occupés ou en préavis',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(AppRadius.pill),
              ),
              child: SizedBox(
                height: 8,
                child: Row(
                  children: [
                    for (final (count, color, _) in slices)
                      if (count > 0)
                        Expanded(
                          flex: count,
                          child: ColoredBox(color: color),
                        ),
                  ],
                ),
              ),
            ),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.xs,
              children: [
                for (final (count, color, label) in slices)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox.square(dimension: 8),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '$label : $count',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
