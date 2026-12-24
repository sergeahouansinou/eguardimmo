import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';

/// Bouton de réglage du grand livre : glyphe, libellé (et détail), chevron.
class const LedgerFilterButton({
  super.key,
  required final IconData icon,
  required final String title,
  required final VoidCallback onTap,
  required final IconData trailing,
  final String? detail,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return InfoCard(
      onTap: onTap,
      semanticLabel:
          semanticLabel ?? (detail == null ? title : '$title : $detail'),
      child: Row(
        children: [
          Icon(icon, size: AppSpacing.icon, color: p.link),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: detail == null ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
                if (detail case final detail?)
                  Text(
                    detail,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(trailing, size: AppSpacing.icon, color: p.textMuted),
        ],
      ),
    );
  }
}
