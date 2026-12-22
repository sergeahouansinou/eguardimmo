import 'package:flutter/material.dart';

import 'planche_dock_action.dart';
import 'planche_dock_scope.dart';
import 'planche_style.dart';
import 'planche_tappable.dart';

enum PlancheGhostTone() {
  accent,
  danger,
  neutral,
}

/// Action secondaire `.btn2` : texte teal sans fond (souligné par défaut),
/// 40 px. Dans le pied flottant elle devient une action empilée, ou une
/// capsule cerclée quand elle y est seule.
class const PlancheGhostButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final PlancheGhostTone tone = PlancheGhostTone.accent,
  final bool underline = true,
  final bool expanded = false,
}) extends StatelessWidget {
  Color get _color => switch (tone) {
    PlancheGhostTone.accent => PlancheColors.accentDark,
    PlancheGhostTone.danger => PlancheColors.error,
    PlancheGhostTone.neutral => PlancheColors.text2,
  };

  @override
  Widget build(BuildContext context) {
    final dock = PlancheDockScope.maybeOf(context);
    final glyph = icon;
    if (dock != null && !dock.soloGhost) {
      return PlancheDockAction(
        label: label,
        onPressed: onPressed,
        color: _color,
        icon: glyph,
      );
    }
    final solo = dock != null;
    final style = PlancheText.button.copyWith(
      color: _color,
      fontWeight: FontWeight.w600,
      decoration: underline && !solo
          ? TextDecoration.underline
          : TextDecoration.none,
      decorationColor: _color,
      decorationThickness: 1,
    );
    return PlancheTappable(
      onTap: onPressed,
      focusRadius: 22,
      semanticLabel: label,
      builder: (context, pressed) => Opacity(
        opacity: onPressed == null ? .45 : 1,
        child: Container(
          width: expanded || solo ? double.infinity : null,
          constraints: const BoxConstraints(
            minHeight: PlancheLayout.controlHeight,
          ),
          padding: EdgeInsets.symmetric(horizontal: solo ? 16 : 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: solo ? PlancheColors.ghostFill : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: solo
                ? Border.all(
                    color: tone == PlancheGhostTone.danger
                        ? PlancheColors.errorBorder
                        : PlancheColors.avatarBorder,
                  )
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: solo ? 8 : 6,
            children: [
              if (glyph != null)
                ExcludeSemantics(child: Icon(glyph, size: 18, color: _color)),
              Flexible(
                child: Text(label, textAlign: TextAlign.center, style: style),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
