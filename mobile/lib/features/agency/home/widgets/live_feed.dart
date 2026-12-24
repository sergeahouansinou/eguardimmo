import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../models/home_blocks.dart';
import 'dash_parts.dart';

/// Flux « En direct » : pastille d'icône, acteur en gras puis libellé, heure à droite.
class const LiveFeed({
  super.key,
  required final List<LiveEntry> entries,
  required final DateTime now,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DashCard(
    child: Column(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const AgHairline(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AgColors.accentTint,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    AgIcons.info,
                    size: 14,
                    color: AgColors.accentDark,
                  ),
                ),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: AgText.of(14, 20),
                      children: [
                        if (entries[i].actor case final actor?)
                          TextSpan(
                            text: '$actor ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        TextSpan(text: entries[i].label),
                      ],
                    ),
                  ),
                ),
                Text(
                  Formatters.shortDateTime(
                    entries[i].occurredAt.toLocal(),
                    now: now,
                  ),
                  style: AgText.small,
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}
