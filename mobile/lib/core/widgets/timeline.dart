import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'status_pill.dart';

class const TimelineEntry({
  required final String title,
  final String? meta,
  final String? body,
  final String? trailing,
  final PillTone tone = PillTone.neutral,
  final IconData? icon,
  final bool upcoming = false,
});

/// Frise verticale : un jalon par ligne, reliés par un filet. Un jalon à venir
/// est creux, un jalon passé est plein de la couleur de son ton.
class const Timeline({super.key, required final List<TimelineEntry> entries})
    extends StatelessWidget {
  static const _rail = 28.0;
  static const _dot = 24.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < entries.length; i++)
          _Row(entry: entries[i], first: i == 0, last: i == entries.length - 1),
      ],
    );
  }
}

class const _Row({
  required final TimelineEntry entry,
  required final bool first,
  required final bool last,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final color = entry.tone.color(p);
    final line = p.border;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: Timeline._rail,
            child: Column(
              children: [
                Container(
                  width: 1.5,
                  height: AppSpacing.xxs,
                  color: first ? Colors.transparent : line,
                ),
                ExcludeSemantics(
                  child: Container(
                    width: Timeline._dot,
                    height: Timeline._dot,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: entry.upcoming
                          ? p.background
                          : Color.alphaBlend(
                              color.withValues(alpha: 0.12),
                              p.surface,
                            ),
                      border: Border.all(
                        color: entry.upcoming ? line : color,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      entry.icon ?? Icons.circle,
                      size: entry.icon == null ? 7 : 13,
                      color: entry.upcoming ? p.textSubtle : color,
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: last ? Colors.transparent : line,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.xs,
                bottom: last ? 0 : AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xxs,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          entry.title,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: entry.upcoming ? p.textMuted : null,
                          ),
                        ),
                      ),
                      if (entry.trailing case final trailing?) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Text(trailing, style: theme.textTheme.labelLarge),
                      ],
                    ],
                  ),
                  if (entry.meta case final meta?)
                    Text(
                      meta,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textMuted,
                      ),
                    ),
                  if (entry.body case final body?)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xxs),
                      child: Text(body, style: theme.textTheme.bodyMedium),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
