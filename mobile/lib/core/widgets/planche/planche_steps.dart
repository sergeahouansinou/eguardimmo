import 'package:flutter/material.dart';

import '../../theme/brightness.dart';
import '../../theme/tokens.dart';
import 'planche_style.dart';

/// Indicateur d'étapes `.steps` : barres de 4 px séparées de 4 px, les
/// étapes atteintes en teal. `current` compte à partir de 0.
class const PlancheSteps({
  super.key,
  required final int total,
  required final int current,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Étape ${current + 1} sur $total',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          spacing: 4,
          children: [
            for (var step = 0; step < total; step++)
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: step <= current
                        ? PlancheColors.accent
                        : EgBrightness.pick(
                            const Color(0xFFDDE4E5),
                            EgTokens.darkBorderDefault,
                          ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: const SizedBox(height: 4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
