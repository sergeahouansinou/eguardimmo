import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_style.dart';

/// Puce de filtre (.chip) : 30 px, blanche ; choisie, fond et filet d'accent.
class const ReservationChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: selected
          ? EgBrightness.pick(
              const Color(0xFFEDF5F7),
              EgTokens.darkActionSubtle,
            )
          : KitColors.card,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? KitColors.accent : KitColors.border),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 30),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? KitColors.accentDark : KitColors.text2,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
