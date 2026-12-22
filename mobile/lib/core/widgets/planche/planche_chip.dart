import 'package:flutter/material.dart';

import 'planche_style.dart';
import 'planche_tappable.dart';

/// Filtre `.chip` : capsule de 30 px (44 px tactiles), blanche et cerclée ;
/// choisie, fond --selected et filet teal. `danger` et `warning` teintent le
/// texte (`.chip.er`, `.chip.wa`).
class const PlancheChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback? onTap,
  final PlancheTone tone = PlancheTone.neutral,
  final IconData? icon,
  final String? count,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final danger = tone == PlancheTone.danger;
    final color = selected
        ? (danger ? PlancheColors.error : PlancheColors.accentDark)
        : switch (tone) {
            PlancheTone.danger => PlancheColors.error,
            PlancheTone.warning => PlancheColors.warning,
            _ => PlancheColors.text2,
          };
    final fill = selected && !danger
        ? PlancheColors.selected
        : PlancheColors.white;
    final edge = selected
        ? (danger ? PlancheColors.error : PlancheColors.accent)
        : PlancheColors.box;
    final glyph = icon;
    final amount = count;
    return PlancheTappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: amount == null ? label : '$label, $amount',
      focusRadius: 22,
      builder: (context, pressed) => Container(
        constraints: const BoxConstraints(minHeight: 30),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: edge),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            if (glyph != null) Icon(glyph, size: 14, color: color),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            if (amount != null)
              Text(
                amount,
                style: TextStyle(fontSize: 12, height: 16 / 12, color: color),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rangée de filtres `.fb` : défilement horizontal, 6 px entre les puces.
class const PlancheChipRow({
  super.key,
  required final List<Widget> chips,
  final EdgeInsetsGeometry padding = EdgeInsets.zero,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(spacing: 6, children: chips),
    );
  }
}
