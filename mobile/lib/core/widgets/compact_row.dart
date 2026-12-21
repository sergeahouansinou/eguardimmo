import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'info_card.dart';

/// Ligne dense d'un registre : titre et valeur sur une ligne, détail
/// discret en dessous, chevron quand la ligne s'ouvre.
class const CompactRow({
  super.key,
  required final String title,
  final String? trailing,
  final String? subtitle,
  final Color? trailingColor,
  final VoidCallback? onTap,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final strong = theme.textTheme.labelLarge;
    return InfoCard(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: strong,
                ),
                if (subtitle case final subtitle?)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing case final trailing?) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(trailing, style: strong?.copyWith(color: trailingColor)),
          ],
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right_rounded,
              size: AppSpacing.icon,
              color: p.textMuted,
            ),
          ],
        ],
      ),
    );
  }
}
