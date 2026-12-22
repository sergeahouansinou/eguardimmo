import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';
import '../models/stock_item.dart';
import 'stock_icons.dart';
import 'stock_tones.dart';

/// Stock actuel de l'article choisi et, une fois la quantité saisie, le stock
/// attendu après l'opération.
class const StockLevelSummary({
  super.key,
  required final StockItem item,
  required final int? next,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final max = item.maxQuantity;
    final after = next;
    return Semantics(
      container: true,
      liveRegion: true,
      label: after == null
          ? 'Stock actuel : ${item.quantity} ${item.unit}'
          : 'Stock actuel : ${item.quantity} ${item.unit}, après : $after',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AgColors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AgColors.control),
          ),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Stock actuel :', style: AgText.small),
                    Text(
                      '${item.quantity}',
                      style: AgText.of(
                        16,
                        20,
                        weight: FontWeight.w700,
                        color: item.level.text,
                      ),
                    ),
                    Text(
                      max == null ? item.unit : '/ $max ${item.unit}',
                      style: AgText.small,
                    ),
                  ],
                ),
              ),
              if (after != null) ...[
                const Icon(StockIcons.arrow, size: 16, color: AgColors.muted),
                Text(
                  '$after',
                  style: AgText.of(
                    16,
                    20,
                    weight: FontWeight.w700,
                    color: after >= item.quantity
                        ? AgColors.accentDark
                        : AgColors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
