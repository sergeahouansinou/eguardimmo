import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Grille `.rc` des codes de secours : une colonne, lignes impaires teintées.
class const RecoveryCodeGrid({super.key, required final List<String> codes})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Codes de secours',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < codes.length; i++)
            ColoredBox(
              color: i.isEven ? PlancheColors.surface : Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Text(
                  codes[i],
                  style: PlancheText.t1.copyWith(
                    fontSize: 13,
                    height: 20 / 13,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
