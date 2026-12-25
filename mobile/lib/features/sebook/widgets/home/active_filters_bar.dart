import 'package:flutter/material.dart';

import 'home_style.dart';

/// Bandeau « n filtres actifs » avec le bouton pour tout effacer.
class const ActiveFiltersBar({
  super.key,
  required final int count,
  required final VoidCallback onClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 3, 4, 3),
      decoration: BoxDecoration(
        color: const Color(0x1AF6465D),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$count filtre${count > 1 ? 's' : ''} actif${count > 1 ? 's' : ''}',
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: HomeColors.error,
            ),
          ),
          Semantics(
            button: true,
            label: 'Effacer les filtres',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClear,
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: HomeColors.errorFill,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Text(
                  'Effacer',
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.onAccent,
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
