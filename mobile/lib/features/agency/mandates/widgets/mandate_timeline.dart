import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../kit/kit_style.dart';

typedef MandateTimelineEntry = ({String title, String detail, bool grey});

/// Frise du mandat (.card.flat > .tl) : points reliés par un trait.
class const MandateTimeline({
  super.key,
  required final List<MandateTimelineEntry> entries,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: KitColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: KitColors.border),
    ),
    child: Column(
      children: [
        for (var i = 0; i < entries.length; i++)
          Stack(
            clipBehavior: Clip.none,
            children: [
              if (i > 0)
                Positioned(
                  left: 17,
                  top: -8,
                  width: 2,
                  height: 16,
                  child: ColoredBox(
                    color: EgBrightness.pick(
                      const Color(0xFFDDE4E5),
                      EgTokens.darkBorderDefault,
                    ),
                  ),
                ),
              Semantics(
                container: true,
                label: '${entries[i].title}, ${entries[i].detail}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: entries[i].grey
                                ? KitColors.control
                                : KitColors.accent,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entries[i].title,
                              style: KitText.title.copyWith(
                                fontSize: 13,
                                height: 20 / 13,
                              ),
                            ),
                            Text(entries[i].detail, style: KitText.tiny),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
