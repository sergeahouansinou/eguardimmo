import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';

/// Ligne de réglage : libellé discret, valeur choisie, chevron. Le texte long
/// passe en ellipse, jamais de débordement.
class const FilterRow({
  super.key,
  required final String label,
  required final String value,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return InfoCard(
      onTap: onTap,
      semanticLabel: '$label : $value',
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(color: p.textMuted),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: theme.textTheme.labelLarge,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            Icons.chevron_right_rounded,
            size: AppSpacing.icon,
            color: p.textMuted,
          ),
        ],
      ),
    );
  }
}
