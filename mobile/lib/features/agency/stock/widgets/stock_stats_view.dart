import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../models/stock_stats.dart';
import 'stock_section_title.dart';

class const StockStatsView({
  super.key,
  required final StockStats stats,
  required final ValueChanged<String> onOpenItem,
}) extends StatelessWidget {
  static const _gap = SizedBox(height: 10);

  @override
  Widget build(BuildContext context) {
    final widest = stats.byCategory.fold<int>(
      1,
      (best, entry) => entry.count > best ? entry.count : best,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Kpis(stats: stats),
        const Padding(
          padding: EdgeInsets.only(top: 26),
          child: StockSectionTitle(title: 'Par catégorie'),
        ),
        _gap,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            spacing: 10,
            children: [
              for (final entry in stats.byCategory)
                _CategoryBar(entry: entry, ratio: entry.count / widest),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 26),
          child: StockSectionTitle(title: 'Top consommés'),
        ),
        _gap,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          child: Column(
            children: [
              if (stats.topConsumed.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Aucune consommation sur les 30 derniers jours.',
                    style: AgText.small,
                  ),
                ),
              for (final entry in stats.topConsumed)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 36),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          entry.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgText.of(14, 20, weight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        '−${entry.quantity}',
                        style: AgText.of(
                          15,
                          20,
                          weight: FontWeight.w700,
                          color: AgColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (stats.lows.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.only(top: 26),
            child: StockSectionTitle(
              title: 'Articles en stock bas',
              rule: false,
            ),
          ),
          _gap,
          AgRegistre(
            children: [
              for (final entry in stats.lows)
                Semantics(
                  button: true,
                  label:
                      '${entry.name}, ${entry.quantity} sur ${entry.minQuantity}',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => onOpenItem(entry.itemId),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        spacing: 10,
                        children: [
                          SizedBox.square(
                            dimension: 8,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AgColors.error,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              entry.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AgText.of(14, 20, weight: FontWeight.w500),
                            ),
                          ),
                          Text(
                            '${entry.quantity} / ${entry.minQuantity}',
                            style: AgText.of(
                              14,
                              20,
                              weight: FontWeight.w700,
                              color: AgColors.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class const _Kpis({required final StockStats stats}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cells = [
      ('Total articles', '${stats.total}', AgColors.successDark),
      ('Actifs', '${stats.active}', AgColors.accentDark),
      ('Stock bas', '${stats.low}', AgColors.error),
      (
        'Valeur totale',
        Formatters.money(stats.valueMinor, currency: stats.currency),
        AgColors.warningDark,
      ),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AgColors.line,
        borderRadius: BorderRadius.circular(AgLayout.radius),
        border: Border.all(color: AgColors.control),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: Column(
          spacing: 1,
          children: [
            for (var row = 0; row < cells.length; row += 2)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 1,
                  children: [
                    for (final cell in cells.skip(row).take(2))
                      Expanded(child: _Kpi(cell: cell)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _Kpi({required final (String, String, Color) cell})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AgColors.card,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(
            cell.$1,
            style: AgText.of(
              12,
              16,
              weight: FontWeight.w500,
              color: AgColors.muted,
            ),
          ),
          Text(
            cell.$2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgText.of(20, 28, weight: FontWeight.w600, color: cell.$3),
          ),
        ],
      ),
    ),
  );
}

class const _CategoryBar({
  required final CategoryCount entry,
  required final double ratio,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      SizedBox(
        width: 92,
        child: Text(
          entry.category.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AgText.small,
        ),
      ),
      Expanded(
        child: ExcludeSemantics(
          child: SizedBox(
            height: 6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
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
                    widthFactor: ratio.clamp(0, 1),
                    child: ColoredBox(
                      color: AgColors.accent,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      SizedBox(
        width: 24,
        child: Text(
          '${entry.count}',
          textAlign: TextAlign.end,
          style: AgText.of(12, 16, weight: FontWeight.w700),
        ),
      ),
    ],
  );
}
