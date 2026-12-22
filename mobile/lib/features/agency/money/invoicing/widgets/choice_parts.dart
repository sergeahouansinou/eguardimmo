import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_radius.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/info_card.dart';
import 'invoicing_icons.dart';

/// Choix exclusif en segments (type d'avoir, tri…) : un seul est actif.
class const SegmentedChoice<T>({
  super.key,
  required final List<(String, T)> options,
  required final T selected,
  required final ValueChanged<T> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          for (final (label, value) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                label: label,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(value),
                  child: Container(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.controlSm,
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: value == selected ? p.surface : null,
                      borderRadius: BorderRadius.circular(AppRadius.sm - 2),
                      border: value == selected
                          ? Border.all(color: p.border)
                          : null,
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: value == selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: value == selected ? p.text : p.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Ligne d'un choix parmi plusieurs (facture à créditer) : pastille radio,
/// titre, détail et valeur à droite.
class const OptionRow({
  super.key,
  required final String title,
  required final String subtitle,
  required final String trailing,
  required final bool selected,
  required final VoidCallback onTap,
  final Color? trailingColor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Semantics(
      selected: selected,
      child: InfoCard(
        onTap: onTap,
        semanticLabel: '$title, $subtitle, $trailing',
        child: Row(
          children: [
            Icon(
              selected ? InvoicingIcons.radioOn : InvoicingIcons.radioOff,
              size: AppSpacing.icon,
              color: selected ? p.primary : p.textMuted,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge,
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              trailing,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: trailingColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Libellé et sous-titre à gauche, interrupteur à droite.
class const SwitchRow({
  super.key,
  required final String title,
  required final String subtitle,
  required final bool value,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.labelLarge),
              Text(subtitle, style: theme.textTheme.labelSmall),
            ],
          ),
        ),
        Semantics(
          label: title,
          child: Switch(value: value, onChanged: onChanged),
        ),
      ],
    );
  }
}

/// Quantité à créditer : retire ou ajoute une unité.
class const QuantityStepper({
  super.key,
  required final String quantity,
  required final VoidCallback? onMinus,
  required final VoidCallback? onPlus,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIconButton(
        icon: InvoicingIcons.minus,
        tooltip: 'Retirer une unité',
        onPressed: onMinus,
      ),
      Semantics(
        label: 'Quantité à créditer : $quantity',
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: AppSpacing.xl),
          child: Text(
            quantity,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      ),
      AppIconButton(
        icon: InvoicingIcons.add,
        tooltip: 'Ajouter une unité',
        onPressed: onPlus,
      ),
    ],
  );
}

/// Deux boutons de même largeur, qui passent l'un sous l'autre si l'écran ou
/// le texte agrandi l'exigent.
class const SplitActions({
  super.key,
  required final Widget left,
  required final Widget right,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final half = (constraints.maxWidth - AppSpacing.sm) / 2;
      final narrow = half < 130;
      final width = narrow ? constraints.maxWidth : half;
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          SizedBox(width: width, child: left),
          SizedBox(width: width, child: right),
        ],
      );
    },
  );
}
