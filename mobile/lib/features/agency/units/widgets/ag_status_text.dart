import 'package:flutter/material.dart';

import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';

/// Statuts séparés par un point médian, sur une ligne qui revient à la ligne
/// plutôt que de déborder aux grandes tailles de texte.
class const AgStatusText({
  super.key,
  required final List<(String, AgTone)> items,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            TextSpan(
              text: '  ·  ',
              style: AgText.of(
                12,
                16,
                weight: FontWeight.w600,
                color: AgColors.faint,
              ),
            ),
          TextSpan(
            text: items[i].$1,
            style: AgText.of(
              12,
              16,
              weight: FontWeight.w600,
              color: items[i].$2.color,
            ),
          ),
        ],
      ],
    ),
  );
}
