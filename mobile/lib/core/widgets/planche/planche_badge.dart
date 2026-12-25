import 'package:flutter/material.dart';

import '../../theme/brightness.dart';
import 'planche_style.dart';

/// Statut `.bd` : texte coloré de 12/16 w600, sans pastille (langage
/// « Registre »). `overlay` donne la puce blanche posée sur une photo.
class const PlancheBadge({
  super.key,
  required final String label,
  final PlancheTone tone = PlancheTone.neutral,
  final IconData? icon,
  final bool overlay = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = overlay ? PlancheColors.text : tone.color;
    final glyph = icon;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        if (glyph != null)
          ExcludeSemantics(child: Icon(glyph, size: 12, color: color)),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
    if (!overlay) return content;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: EgBrightness.pick(
          const Color(0xF2FFFFFF),
          const Color(0xF21F1F1F),
        ),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: content,
      ),
    );
  }
}

/// Plusieurs statuts côte à côte, séparés par « · » comme `.bd + .bd`.
class const PlancheBadgeRow({
  super.key,
  required final List<PlancheBadge> badges,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 2,
      children: [
        for (var i = 0; i < badges.length; i++) ...[
          if (i > 0)
            ExcludeSemantics(
              child: Text('·', style: TextStyle(color: PlancheColors.chevron)),
            ),
          badges[i],
        ],
      ],
    );
  }
}
