import 'package:flutter/material.dart';

import 'planche_tappable.dart';

/// Action texte telle que le pied flottant la dessine : icône de 16 px
/// au-dessus d'un libellé de 11 px, sans soulignement.
class const PlancheDockAction({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  required final Color color,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final glyph = icon;
    return PlancheTappable(
      onTap: onPressed,
      minWidth: 64,
      focusRadius: 20,
      builder: (context, pressed) => Opacity(
        opacity: onPressed == null ? .45 : (pressed ? .6 : 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (glyph != null)
                ExcludeSemantics(child: Icon(glyph, size: 16, color: color)),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  height: 13 / 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
