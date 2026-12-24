import 'package:flutter/material.dart';

import 'planche_divider.dart';
import 'planche_style.dart';

/// Ligne clé-valeur `.kvr` : clé discrète à gauche, valeur w600 alignée à
/// droite. Les deux côtés passent à la ligne plutôt que de déborder.
class const PlancheKeyValue({
  super.key,
  required final String label,
  required final String value,
  final PlancheTone? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = tone?.color ?? PlancheColors.text;
    return Semantics(
      container: true,
      label: '$label : $value',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 8,
          children: [
            Flexible(child: Text(label, style: PlancheText.keyValue)),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: PlancheText.keyValue.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Suite de [PlancheKeyValue] séparées par un filet, sans filet final.
class const PlancheKeyValueList({
  super.key,
  required final List<PlancheKeyValue> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const PlancheDivider(light: true),
          rows[i],
        ],
      ],
    );
  }
}
