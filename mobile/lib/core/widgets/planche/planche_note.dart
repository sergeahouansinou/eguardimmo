import 'package:flutter/material.dart';

import 'planche_style.dart';

/// Note `.note` : 12/16 discret, icône de 14 px devant. `tone` colore le
/// texte (`cer`, `cok`…).
class const PlancheNote({
  super.key,
  required final String text,
  final IconData? icon,
  final PlancheTone tone = PlancheTone.neutral,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = tone.color;
    final glyph = icon;
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          if (glyph != null)
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(glyph, size: 14, color: color),
              ),
            ),
          Expanded(
            child: Text(text, style: PlancheText.t2.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
