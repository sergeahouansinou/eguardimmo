import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Segments de largeurs inégales (`flex` 1, 1, 1,8 de la planche 106), au
/// même dessin que `PlancheSegments`, dont le kit ne règle pas les largeurs.
class const WeightedSegments<T>({
  super.key,
  required final List<(T, String, double)> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
  required final String semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticLabel,
    child: Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: PlancheColors.warnTint,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        spacing: 2,
        children: [
          for (final (value, label, weight) in options)
            Expanded(
              flex: (weight * 10).round(),
              child: Semantics(
                button: true,
                selected: value == selected,
                label: label,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(value),
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected
                          ? PlancheColors.white
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: value == selected
                          ? Border.all(color: PlancheColors.border)
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: value == selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: value == selected
                              ? PlancheColors.text
                              : PlancheColors.text2,
                        ),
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
