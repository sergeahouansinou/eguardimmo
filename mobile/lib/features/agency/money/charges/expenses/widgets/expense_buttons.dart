import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_radius.dart';
import '../../../../../../core/theme/app_spacing.dart';

/// Bouton plein en gélule : action principale d'une feuille ou d'un pied de page.
class const ExpensePrimaryButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool loading = false,
  final bool danger = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final background = danger ? p.danger : p.primary;
    final foreground = danger ? p.onDanger : p.onPrimary;
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background.withValues(alpha: .5),
        disabledForegroundColor: foreground.withValues(alpha: .7),
        minimumSize: const Size(0, AppSpacing.control),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
        ),
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      child: loading
          ? SizedBox.square(
              dimension: AppSpacing.lg,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.sm - 2,
              children: [
                if (icon != null) ExcludeSemantics(child: Icon(icon, size: 18)),
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}

/// Action textuelle sans soulignement, avec icône facultative.
class const ExpenseTextAction({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
  final bool small = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = danger ? p.onDangerSoft : p.onPrimarySoft;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      color: onPressed == null ? color.withValues(alpha: .5) : color,
      fontWeight: FontWeight.w600,
      fontSize: small ? 13 : 14,
    );
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(AppSpacing.sm),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: AppSpacing.controlSm + (small ? 0 : AppSpacing.sm),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs + 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.xs,
            children: [
              if (icon != null)
                ExcludeSemantics(
                  child: Icon(icon, size: small ? 14 : 18, color: style?.color),
                ),
              Flexible(child: Text(label, style: style)),
            ],
          ),
        ),
      ),
    );
  }
}
