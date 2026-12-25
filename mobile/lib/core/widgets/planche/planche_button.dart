import 'package:flutter/material.dart';

import 'planche_dock_scope.dart';
import 'planche_style.dart';
import 'planche_tappable.dart';

enum PlancheButtonTone() {
  primary,
  danger,
  destructive,
}

/// Bouton plein `.btn` : 40 px, capsule teal, une seule action pleine par
/// écran. `destructive` est la capsule rouge pleine (suppression définitive).
/// Désactivé (`onPressed` nul) : opacité .45, ou gris plein dans le
/// pied flottant. `loading` ignore les appuis et annonce l'attente.
class const PlancheButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final PlancheButtonTone tone = PlancheButtonTone.primary,
  final bool loading = false,
  final bool expanded = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dock = PlancheDockScope.maybeOf(context);
    final inDock = dock != null;
    final compact = dock?.compact ?? false;
    final disabled = onPressed == null;
    final danger = tone == PlancheButtonTone.danger;
    final solid = tone == PlancheButtonTone.destructive;
    final grey = disabled && inDock;
    final fill = grey
        ? PlancheColors.disabledFill
        : solid
        ? PlancheColors.errorFill
        : danger
        ? PlancheColors.card
        : PlancheColors.accentFill;
    final ink = grey
        ? PlancheColors.disabledText
        : danger
        ? PlancheColors.error
        : PlancheColors.onAccent;
    final glyph = compact ? null : icon;
    final style = PlancheText.button.copyWith(
      fontSize: compact ? 13 : 14,
      color: ink,
    );
    final motion = plancheMotion(context, 120);
    return PlancheTappable(
      onTap: loading ? null : onPressed,
      focusRadius: 22,
      semanticLabel: loading ? '$label, en cours' : label,
      builder: (context, pressed) => AnimatedScale(
        scale: pressed ? .97 : 1,
        duration: motion,
        child: Opacity(
          opacity: disabled && !inDock ? .45 : 1,
          child: Container(
            width: expanded || inDock ? double.infinity : null,
            constraints: const BoxConstraints(
              minHeight: PlancheLayout.controlHeight,
            ),
            padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(20),
              border: danger && !grey
                  ? Border.all(color: PlancheColors.errorBorder)
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                if (loading)
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ink,
                    ),
                  )
                else if (glyph != null)
                  ExcludeSemantics(child: Icon(glyph, size: 18, color: ink)),
                Flexible(
                  child: Text(label, textAlign: TextAlign.center, style: style),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
