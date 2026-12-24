import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import 'expense_icons.dart';
import 'form/fieldset.dart';

class const QuickFillAction({
  required final String label,
  required final IconData icon,
  required final VoidCallback? onPressed,
});

/// « Remplir plus vite » : raccourcis de saisie, puis le message du dernier
/// raccourci avec son annulation.
class const QuickFillBar({
  super.key,
  required final List<QuickFillAction> actions,
  final String? message,
  final bool failed = false,
  final VoidCallback? onUndo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: 'Remplir plus vite',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.border),
          borderRadius: BorderRadius.circular(FormMetrics.radius),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(FormMetrics.radius - 1),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) VerticalDivider(width: 1, color: p.border),
                      Expanded(
                        child: InkWell(
                          onTap: actions[i].onPressed,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 62),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.sm,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                spacing: AppSpacing.xs,
                                children: [
                                  ExcludeSemantics(
                                    child: Icon(
                                      actions[i].icon,
                                      size: 21,
                                      color: p.onPrimarySoft,
                                    ),
                                  ),
                                  Text(
                                    actions[i].label,
                                    textAlign: TextAlign.center,
                                    style: theme.labelMedium?.copyWith(
                                      color: p.onPrimarySoft,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (message != null) ...[
                Divider(height: 1, color: p.border),
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: FormMetrics.inset,
                      vertical: AppSpacing.sm + 1,
                    ),
                    child: Row(
                      spacing: AppSpacing.sm,
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            failed
                                ? ExpenseIcons.caution
                                : ExpenseIcons.checked,
                            size: 16,
                            color: failed ? p.onDangerSoft : p.onSuccessSoft,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            message!,
                            style: theme.bodySmall?.copyWith(
                              color: failed ? p.onDangerSoft : p.textMuted,
                            ),
                          ),
                        ),
                        if (onUndo != null)
                          InkWell(
                            onTap: onUndo,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                minHeight: AppSpacing.controlSm,
                              ),
                              child: Center(
                                child: Text(
                                  'Annuler',
                                  style: theme.labelMedium?.copyWith(
                                    color: p.onPrimarySoft,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
