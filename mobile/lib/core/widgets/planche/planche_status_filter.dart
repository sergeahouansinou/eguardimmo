import 'package:flutter/material.dart';

import 'planche_icons.dart';
import 'planche_style.dart';

/// Option d'un [PlancheStatusFilter] ; `count` s'affiche à droite du libellé.
class const PlancheStatusOption<T>({
  required final T value,
  required final String label,
  final int? count,
}) {}

/// Sélecteur de statut `.stf` : bouton blanc cerclé qui montre l'option
/// courante, liste déroulante `.stf-m` avec coche sur l'option choisie. Le
/// bouton passe en teal dès qu'une option autre que la première est active.
class const PlancheStatusFilter<T>({
  super.key,
  required final List<PlancheStatusOption<T>> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
  final String label = 'Filtrer par statut',
  final double height = 36,
  final double maxWidth = 168,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final current = options.firstWhere(
      (option) => option.value == selected,
      orElse: () => options.first,
    );
    final active = current.value != options.first.value;
    final color = active ? PlancheColors.accentDark : PlancheColors.text;
    final chevron = active ? PlancheColors.accent : PlancheColors.control;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: PopupMenuButton<T>(
        tooltip: label,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        color: PlancheColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shadowColor: const Color(0x290B2E38),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 190, maxWidth: 280),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PlancheLayout.cardRadius),
          side: const BorderSide(color: PlancheColors.box),
        ),
        onSelected: onSelected,
        itemBuilder: (context) => [
          for (final (index, option) in options.indexed)
            PopupMenuItem<T>(
              value: option.value,
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: index == 0
                      ? null
                      : const Border(
                          top: BorderSide(color: PlancheColors.line),
                        ),
                ),
                child: Semantics(
                  selected: option.value == selected,
                  child: Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text(
                          option.label,
                          style: TextStyle(
                            fontSize: 14,
                            height: 20 / 14,
                            fontWeight: option.value == selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: option.value == selected
                                ? PlancheColors.accentDark
                                : PlancheColors.text,
                          ),
                        ),
                      ),
                      if (option.count case final count?)
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 13,
                            color: PlancheColors.muted,
                          ),
                        ),
                      if (option.value == selected)
                        const ExcludeSemantics(
                          child: Icon(
                            PlancheIcons.checkmark,
                            size: 16,
                            color: PlancheColors.accent,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
        child: Semantics(
          button: true,
          label: label,
          value: current.label,
          excludeSemantics: true,
          child: Container(
            height: height,
            constraints: const BoxConstraints(minWidth: 44),
            padding: const EdgeInsets.only(left: 12, right: 8),
            decoration: BoxDecoration(
              color: PlancheColors.white,
              borderRadius: BorderRadius.circular(PlancheLayout.fieldRadius),
              border: Border.all(
                color: active ? PlancheColors.accent : PlancheColors.box,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                Flexible(
                  child: Text(
                    current.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                Icon(PlancheIcons.chevronDown, size: 13, color: chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
