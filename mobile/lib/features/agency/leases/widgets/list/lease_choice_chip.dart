import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';

/// Pastille de choix (.chip) : 30 px, blanche, cerclée ; teintée si choisie.
class const LeaseChoiceChip({
  super.key,
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? KitColors.accentTint : KitColors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? Colors.transparent : KitColors.border,
            ),
          ),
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
    );
  }
}
