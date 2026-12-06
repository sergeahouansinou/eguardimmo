import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import 'info_card.dart';
import 'status_pill.dart';

/// Ligne de registre : titre et montant sur la première ligne, détail
/// discret dessous, puis statut à gauche et note à droite.
class const RegisterRow({
  super.key,
  required final String title,
  final String? amount,
  final String? subtitle,
  final Widget? status,
  final String? note,
  final VoidCallback? onTap,
  final String? semanticLabel,
  final IconData? icon,
  final PillTone iconTone = PillTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final strong = theme.textTheme.labelLarge;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(title, style: strong)),
            if (amount case final amount?) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(amount, style: strong),
            ],
          ],
        ),
        if (subtitle case final subtitle?)
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(color: p.textMuted),
          ),
        if (status != null || note != null)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xxs,
            children: [
              status ?? const SizedBox.shrink(),
              if (note case final note?)
                Text(note, style: theme.textTheme.labelMedium),
            ],
          ),
      ],
    );
    final tone = iconTone.color(p);
    return InfoCard(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon case final icon?) ...[
            ExcludeSemantics(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.alphaBlend(
                    tone.withValues(alpha: 0.1),
                    p.surface,
                  ),
                ),
                child: Icon(icon, size: 18, color: tone),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(child: content),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Icon(
                Icons.chevron_right_rounded,
                size: AppSpacing.icon,
                color: p.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
