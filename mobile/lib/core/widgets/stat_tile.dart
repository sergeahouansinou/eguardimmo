import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'status_pill.dart';

/// Un chiffre clé : libellé discret, valeur, précision. Posé dans un registre
/// ([StatTilePair]) il n'a pas de cadre propre.
class const StatTile({
  super.key,
  required final String label,
  required final String value,
  final String? detail,
  final PillTone detailTone = PillTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w400,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: AppSpacing.xxs),
              Text(
                detail!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: detailTone.color(p),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Deux chiffres clés côte à côte, séparés par un filet vertical.
class const StatTilePair({
  super.key,
  required final StatTile left,
  required final StatTile right,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: left),
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: context.palette.border,
          ),
          Expanded(child: right),
        ],
      ),
    );
  }
}
