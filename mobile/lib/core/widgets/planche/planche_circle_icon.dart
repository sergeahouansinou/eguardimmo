import 'package:flutter/material.dart';

import 'planche_style.dart';

/// Pastille d'icône `.circ` : disque teinté et glyphe centré (72 px et 32 px
/// par défaut, 56 px et 26 px pour l'en-tête d'un formulaire).
class const PlancheCircleIcon({
  super.key,
  required final IconData icon,
  final double size = 72,
  final double glyph = 32,
  final PlancheTone tone = PlancheTone.info,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final info = tone == PlancheTone.info;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: info ? PlancheColors.infoTint : tone.tint,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: glyph,
          color: info ? PlancheColors.accent : tone.color,
        ),
      ),
    );
  }
}
