import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_style.dart';
import '../models/stock_item.dart';
import 'stock_icons.dart';
import 'stock_tones.dart';

class const StockFact({
  required final String label,
  required final String value,
  final Color? color,
});

/// Lignes « libellé à gauche, valeur en gras à droite » séparées par un filet.
class const StockFacts({
  super.key,
  required final List<StockFact> facts,
  final String? footnote,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final fact in facts)
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AgColors.line)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: 8,
              children: [
                Flexible(
                  child: Text(
                    fact.label,
                    style: AgText.of(13, 20, color: AgColors.muted),
                  ),
                ),
                Expanded(
                  child: Text(
                    fact.value,
                    textAlign: TextAlign.end,
                    style: AgText.of(
                      13,
                      20,
                      weight: FontWeight.w600,
                      color: fact.color ?? AgColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      if (footnote != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(footnote!, style: AgText.small),
        ),
    ],
  );
}

class const StockLevelCard({
  super.key,
  required final StockItem item,
  required final String? restock,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final level = item.level;
    final max = item.maxQuantity;
    return Semantics(
      container: true,
      label: max == null
          ? 'Stock : ${item.quantity} ${item.unit}'
          : 'Stock à ${item.percent} % du maximum',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 8,
            children: [
              Text(
                'Stock',
                style: AgText.of(
                  11,
                  14,
                  weight: FontWeight.w700,
                  color: AgColors.muted,
                ),
              ),
              Expanded(
                child: Text(
                  'Seuil min : ${item.minQuantity}',
                  textAlign: TextAlign.end,
                  style: AgText.tiny,
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            spacing: 6,
            children: [
              Text(
                '${item.quantity}',
                style: AgText.of(
                  28,
                  34,
                  weight: FontWeight.w700,
                  color: level.text,
                ),
              ),
              Flexible(
                child: Text(
                  max == null ? item.unit : '/ $max ${item.unit}',
                  style: AgText.small,
                ),
              ),
            ],
          ),
          ExcludeSemantics(
            child: SizedBox(
              height: 8,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: EgBrightness.pick(
                          const Color(0xFFE0E0E0),
                          EgTokens.darkBgMuted,
                        ),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: item.percent / 100,
                      child: ColoredBox(
                        color: level.bar,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (restock != null)
            Text('Dernier réappro : $restock', style: AgText.tiny),
        ],
      ),
    );
  }
}

class const StockLowBanner({super.key, required final int minimum})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
    decoration: BoxDecoration(
      color: AgColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AgColors.control),
    ),
    child: Semantics(
      liveRegion: true,
      child: Row(
        spacing: 10,
        children: [
          Icon(StockIcons.alert, size: 20, color: AgColors.error),
          Expanded(
            child: Text(
              'Stock en dessous du seuil minimum ($minimum). Réapprovisionnement recommandé.',
              style: AgText.body,
            ),
          ),
        ],
      ),
    ),
  );
}

class const StockQuickAction({
  super.key,
  required final String label,
  required final IconData icon,
  required final Color color,
  required final VoidCallback onTap,
  final bool filled = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: filled ? AgColors.accentFill : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(icon, size: 18, color: filled ? AgColors.onAccent : color),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgText.of(
                      13,
                      20,
                      weight: FontWeight.w600,
                      color: filled ? AgColors.onAccent : color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
