import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../ui/ag_style.dart';
import '../models/stock_movement.dart';
import 'stock_icons.dart';
import 'stock_tones.dart';

/// Ligne de mouvement : barre de couleur du type, quantité signée, stock
/// avant et après, auteur et date. [showItem] : nom de l'article en tête
/// (journal) ou type seul (fiche d'un article).
class const StockMovementTile({
  super.key,
  required final StockMovement movement,
  final bool showItem = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final kind = movement.kind;
    final reason = movement.reason;
    final quantity = Text(
      signedQuantity(movement.quantity),
      style: AgText.of(
        15,
        20,
        weight: FontWeight.w700,
        color: quantityColor(movement.quantity),
      ),
    );
    final badge = Text(
      kind.label,
      style: AgText.of(12, 16, weight: FontWeight.w600, color: kind.badge),
    );
    return Semantics(
      container: true,
      label:
          '${movement.itemName}, ${kind.label} ${signedQuantity(movement.quantity)}, '
          'de ${movement.quantityBefore} à ${movement.quantityAfter}',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: 4, child: ColoredBox(color: kind.bar)),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 4,
                      children: [
                        if (showItem)
                          Row(
                            spacing: 8,
                            children: [
                              Expanded(
                                child: Text(
                                  movement.itemName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgText.row,
                                ),
                              ),
                              quantity,
                            ],
                          ),
                        Row(
                          spacing: 6,
                          children: [
                            Flexible(child: badge),
                            if (reason != null && showItem)
                              Expanded(
                                child: Text(
                                  reason,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgText.small,
                                ),
                              )
                            else
                              const Spacer(),
                            if (!showItem) quantity,
                          ],
                        ),
                        if (reason != null && !showItem)
                          Text(reason, style: AgText.small),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 4,
                              children: [
                                Text(
                                  '${movement.quantityBefore}',
                                  style: AgText.tiny,
                                ),
                                const Icon(
                                  StockIcons.arrow,
                                  size: 11,
                                  color: AgColors.muted,
                                ),
                                Text(
                                  '${movement.quantityAfter}',
                                  style: AgText.tiny,
                                ),
                              ],
                            ),
                            _Fact(StockIcons.person, movement.actorName),
                            _Fact(
                              StockIcons.calendar,
                              Formatters.dateLong(movement.createdAt.toLocal()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Fact(final IconData icon, final String text)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Icon(icon, size: 12, color: AgColors.muted),
      Flexible(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AgText.tiny,
        ),
      ),
    ],
  );
}
