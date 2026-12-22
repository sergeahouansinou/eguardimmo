import 'package:flutter/material.dart';

import 'planche_dock_action.dart';
import 'planche_dock_scope.dart';
import 'planche_style.dart';
import 'planche_tappable.dart';

enum PlancheTextTone() {
  accent,
  danger,
  neutral,
}

/// Bouton texte `.txt` : 40 px (variante `small` 32 px, 13 px), teal, souligné
/// par défaut ; `danger` pour une action destructive. L'icône suit le
/// libellé, ou le précède dans le pied flottant.
class const PlancheTextButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final PlancheTextTone tone = PlancheTextTone.accent,
  final bool small = false,
  final bool underline = true,
  final bool iconFirst = false,
  final String? semanticLabel,
}) extends StatelessWidget {
  Color get _color => switch (tone) {
    PlancheTextTone.accent => PlancheColors.accentDark,
    PlancheTextTone.danger => PlancheColors.error,
    PlancheTextTone.neutral => PlancheColors.text2,
  };

  @override
  Widget build(BuildContext context) {
    final glyph = icon;
    if (PlancheDockScope.maybeOf(context) != null) {
      return PlancheDockAction(
        label: label,
        onPressed: onPressed,
        color: _color,
        icon: glyph,
      );
    }
    final style = TextStyle(
      fontSize: small ? 13 : 14,
      height: (small ? 18 : 20) / (small ? 13 : 14),
      fontWeight: FontWeight.w600,
      color: _color,
      decoration: underline ? TextDecoration.underline : TextDecoration.none,
      decorationColor: _color,
      decorationThickness: 1,
    );
    return PlancheTappable(
      onTap: onPressed,
      semanticLabel: semanticLabel ?? label,
      builder: (context, pressed) => Opacity(
        opacity: onPressed == null ? .45 : (pressed ? .6 : 1),
        child: Container(
          constraints: BoxConstraints(minHeight: small ? 32 : 40),
          padding: EdgeInsets.symmetric(horizontal: small ? 4 : 6),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (glyph != null && iconFirst)
                ExcludeSemantics(child: Icon(glyph, size: 14, color: _color)),
              Flexible(child: Text(label, style: style)),
              if (glyph != null && !iconFirst)
                ExcludeSemantics(child: Icon(glyph, size: 14, color: _color)),
            ],
          ),
        ),
      ),
    );
  }
}
