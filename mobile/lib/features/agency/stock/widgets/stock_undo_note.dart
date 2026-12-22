import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import 'stock_icons.dart';

/// Confirmation d’un remplissage automatique, avec retour à la saisie précédente.
class const StockUndoNote({
  super.key,
  required final String message,
  required final VoidCallback onUndo,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: AgColors.white,
        borderRadius: BorderRadius.circular(AgLayout.radius),
        border: Border.all(color: AgColors.control),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Row(
          spacing: 8,
          children: [
            const Icon(StockIcons.done, size: 16, color: AgColors.successDark),
            Expanded(
              child: Text(
                message,
                style: AgText.of(12, 16, color: AgColors.text2),
              ),
            ),
            Semantics(
              button: true,
              label: 'Annuler',
              excludeSemantics: true,
              child: InkWell(
                onTap: onUndo,
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 44,
                    minWidth: 44,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Center(
                      child: Text('Annuler', style: AgText.linkSmall),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
