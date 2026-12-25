import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_glyph.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../models/stock_item.dart';
import 'stock_icons.dart';
import 'stock_tones.dart';

class const StockItemTile({
  super.key,
  required final StockItem item,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static Color get _track =>
      EgBrightness.pick(const Color(0xFFE0E0E0), EgTokens.darkBgMuted);

  @override
  Widget build(BuildContext context) {
    final level = item.level;
    final max = item.maxQuantity;
    final flag = !item.active
        ? ('Inactif', AgColors.muted)
        : item.low
        ? ('Stock bas', AgColors.error)
        : null;
    final supplier = item.supplier?.name;
    return Semantics(
      button: true,
      label: '${item.name}, ${item.quantity} ${item.unit}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: item.active ? 1 : .7,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: Center(child: StockCategoryIcon(item.category)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, box) => Row(
                          spacing: 8,
                          children: [
                            Expanded(
                              child: Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AgText.row,
                              ),
                            ),
                            if (flag != null)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: box.maxWidth / 2,
                                ),
                                child: Text(
                                  flag.$1,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgText.of(
                                    12,
                                    16,
                                    weight: FontWeight.w600,
                                    color: flag.$2,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Wrap(
                          spacing: 6,
                          children: [
                            Text(
                              item.category.cardLabel,
                              style: AgText.of(
                                12,
                                16,
                                weight: FontWeight.w600,
                                color: AgColors.successDark,
                              ),
                            ),
                            Text(
                              item.unit,
                              style: AgText.of(
                                12,
                                16,
                                weight: FontWeight.w600,
                                color: AgColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        spacing: 4,
                        children: [
                          Text(
                            '${item.quantity}',
                            style: AgText.of(
                              15,
                              20,
                              weight: FontWeight.w700,
                              color: level.text,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              max == null ? item.unit : '/ $max ${item.unit}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AgText.small,
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: ExcludeSemantics(
                          child: SizedBox(
                            height: 4,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    child: ColoredBox(color: _track),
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
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          spacing: 8,
                          children: [
                            if (supplier != null)
                              Expanded(
                                child: _Meta(
                                  icon: AgGlyph(
                                    AgGlyphs.box,
                                    size: 12,
                                    color: AgColors.muted,
                                  ),
                                  text: supplier,
                                ),
                              )
                            else
                              const Spacer(),
                            Expanded(
                              child: _Meta(
                                icon: Icon(
                                  StockIcons.building,
                                  size: 12,
                                  color: AgColors.muted,
                                ),
                                text: item.property?.name ?? 'Stock général',
                                end: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(AgIcons.chevron, size: 16, color: AgColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Meta({
  required final Widget icon,
  required final String text,
  final bool end = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: end ? MainAxisAlignment.end : MainAxisAlignment.start,
    spacing: 4,
    children: [
      icon,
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
