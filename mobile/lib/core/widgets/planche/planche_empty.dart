import 'package:flutter/material.dart';

import 'planche_style.dart';

/// État vide `.emp` : message centré, sans cadre. Une pastille d'icône
/// (`.circ`, 72 px) n'apparaît que si la planche en dessine une.
class const PlancheEmpty({
  super.key,
  required final String title,
  final String? message,
  final IconData? icon,
  final PlancheTone tone = PlancheTone.info,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final glyph = icon;
    final detail = message;
    final wash = tone == PlancheTone.info ? PlancheColors.infoTint : tone.tint;
    final ink = tone == PlancheTone.info ? PlancheColors.accent : tone.color;
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (glyph != null)
              ExcludeSemantics(
                child: Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: wash,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(glyph, size: 32, color: ink),
                ),
              ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: PlancheText.h.copyWith(fontSize: 15, height: 20 / 15),
            ),
            if (detail != null)
              Text(detail, textAlign: TextAlign.center, style: PlancheText.t2),
          ],
        ),
      ),
    );
  }
}
