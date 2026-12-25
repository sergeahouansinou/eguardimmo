import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import 'planche_style.dart';

/// Bouton plein de la maquette (`.btn`) : capsule de 40 px, texte de 14 gras.
/// [color] remplace le bleu (rouge de suppression, nuit, bleu foncé).
class const PlancheButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  Color? color,
  final bool loading = false,
  final bool expanded = true,
  final double height = 40,
  final double fontSize = 14,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? PlancheColors.accent;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    final background = onPressed == null && !loading
        ? EgBrightness.pick(const Color(0xFFE3EAEC), EgTokens.darkBgDisabled)
        : EgBrightness.fill(color);
    final foreground = onPressed == null && !loading
        ? PlancheColors.control
        : Colors.white;
    final content = loading
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (icon != null) Icon(icon, size: 18, color: foreground),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: fontSize,
                    height: 20 / 14,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
              ],
            ),
          );
    final button = Semantics(
      button: true,
      enabled: !disabled,
      label: loading ? '$label, en cours' : label,
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(height / 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: disabled ? null : onPressed,
          child: Container(
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: content,
          ),
        ),
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Bouton texte (`.btn2`, `.txt`) : sans fond ni soulignement, bleu foncé
/// gras ; [danger] le passe au rouge, [neutral] au gris.
class const PlancheTextButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
  final bool neutral = false,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final foreground =
        color ??
        (danger
            ? PlancheColors.error
            : neutral
            ? PlancheColors.text2
            : PlancheColors.accentDark);
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 4,
              children: [
                if (icon != null) Icon(icon, size: 17, color: foreground),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.button.copyWith(
                      color: onPressed == null
                          ? foreground.withValues(alpha: .45)
                          : foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton blanc cerclé (`.btn2` d'un formulaire ou d'une feuille) : capsule de
/// 40 px, bordure de 1 px.
class const PlancheOutlineButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  Color? color,
  Color? borderColor,
  final bool expanded = true,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? PlancheColors.accentDark;

  final Color? _borderColor = borderColor;
  Color get borderColor => _borderColor ?? PlancheColors.border;
  @override
  Widget build(BuildContext context) {
    final button = Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: borderColor)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (icon != null) Icon(icon, size: 17, color: color),
                  Text(
                    label,
                    maxLines: 1,
                    style: PlancheText.button.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}
