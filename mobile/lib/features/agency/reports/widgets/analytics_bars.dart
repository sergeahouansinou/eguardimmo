import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import 'analytics_format.dart';

class const MonthBarData({
  required final DateTime month,
  required final int first,
  required final int second,
  required final String semanticLabel,
}) {}

/// Barres jumelées par mois (deux séries), sans dépendance : la hauteur d'une
/// barre est une proportion d'affichage du plus grand montant de la période.
class const MonthBars({
  super.key,
  required final List<MonthBarData> data,
  required final String firstLabel,
  required final String secondLabel,
}) extends StatelessWidget {
  static const _height = 112.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    final peak = data.fold<int>(
      0,
      (top, entry) =>
          [top, entry.first, entry.second].reduce((a, b) => a > b ? a : b),
    );
    return Semantics(
      container: true,
      label: [for (final entry in data) entry.semanticLabel].join(' ; '),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final entry in data)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: _Bar(
                                value: entry.first,
                                peak: peak,
                                color: p.link,
                              ),
                            ),
                            const SizedBox(width: 1),
                            Expanded(
                              child: _Bar(
                                value: entry.second,
                                peak: peak,
                                color: p.onWarningSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: p.border),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (final entry in data)
                  Expanded(
                    child: Text(
                      data.length > 6
                          ? AnalyticsFormat.monthLetter(entry.month)
                          : AnalyticsFormat.monthShort(entry.month),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: p.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.xs,
              children: [
                _Legend(color: p.link, label: firstLabel),
                _Legend(color: p.onWarningSoft, label: secondLabel),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class const _Bar({
  required final int value,
  required final int peak,
  required final Color color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (peak <= 0 || value <= 0) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.bottomCenter,
      child: FractionallySizedBox(
        heightFactor: value / peak,
        widthFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
          ),
          child: const SizedBox(height: 2),
        ),
      ),
    );
  }
}

class const _Legend({required final Color color, required final String label})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: 8),
      ),
      const SizedBox(width: AppSpacing.xs),
      Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: context.palette.textMuted),
      ),
    ],
  );
}
