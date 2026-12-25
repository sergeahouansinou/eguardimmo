import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_radius.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../org_ui/ag_style.dart';
import 'fieldset.dart';

/// Pastille de choix du formulaire : cadre fin, teinte accent quand elle est
/// retenue.
class const ExpenseChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme.labelMedium;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.controlSm),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: selected ? p.primarySoft : p.surface,
            shape: StadiumBorder(
              side: BorderSide(color: selected ? p.primary : p.border),
            ),
          ),
          child: Text(
            label,
            style: theme?.copyWith(
              color: selected ? p.onPrimarySoft : p.textMuted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Pastilles sur une ligne qui défile jusqu'aux bords du cadre.
class const ChipScroller({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: FormMetrics.inset),
    child: Row(spacing: AppSpacing.sm - 2, children: children),
  );
}

/// Pastilles qui passent à la ligne (zone sans cadre).
class const ChipWrap({super.key, required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm - 2,
    runSpacing: AppSpacing.sm - 2,
    children: children,
  );
}

/// Segments exclusifs : le segment retenu se détache sur le fond.
class const SegmentedChoice<T>({
  super.key,
  required final List<(T, String)> options,
  required final T value,
  required final ValueChanged<T> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme.labelMedium;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Row(
          spacing: 2,
          children: [
            for (final (option, label) in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: option == value,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onChanged(option),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.controlSm,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                      ),
                      alignment: Alignment.center,
                      decoration: option == value
                          ? BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: p.border),
                            )
                          : null,
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: theme?.copyWith(
                          fontWeight: option == value
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: option == value ? p.text : p.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rangée avec interrupteur : le libellé annonce l'état à la lecture d'écran.
class const SwitchRow({
  super.key,
  required final String label,
  required final String semanticLabel,
  required final bool value,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  static const _width = 48.0;
  static const _height = 28.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      container: true,
      toggled: value,
      label: semanticLabel,
      onTap: () => onChanged(!value),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: FormMetrics.rowHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: FormMetrics.inset,
              vertical: AppSpacing.xs + 2,
            ),
            child: Row(
              spacing: AppSpacing.md - 2,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: _width,
                  height: _height,
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: value
                        ? p.primary
                        : p.borderStrong.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AgC.card,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: p.text.withValues(alpha: .3),
                          blurRadius: 3,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const SizedBox.square(dimension: 24),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
