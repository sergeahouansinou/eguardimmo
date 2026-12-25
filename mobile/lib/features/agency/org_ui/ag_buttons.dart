import 'package:flutter/material.dart';

import 'ag_style.dart';

/// Bouton plein en pilule (`.btn`) : 40 px dans le contenu.
class const AgButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final bool danger = false,
  final bool expanded = true,
  final bool busy = false,
  final IconData? icon,
  final double height = 40,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final fill = danger ? AgC.errorFill : AgC.accentFill;
    final button = Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: enabled ? fill : AgC.disabled,
        borderRadius: BorderRadius.circular(height / 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(height / 2),
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  if (busy)
                    SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AgC.onDisabled,
                      ),
                    )
                  else if (icon != null)
                    Icon(
                      icon,
                      size: 18,
                      color: enabled ? Colors.white : AgC.onDisabled,
                    ),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: enabled ? Colors.white : AgC.onDisabled,
                      ),
                    ),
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

/// Bouton texte (`.btn2`, `.txt`) : lien teal sans fond, 40 px de haut.
class const AgTextButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool danger = false,
  final bool underline = false,
  final bool expanded = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = danger ? AgC.error : AgC.accentDark;
    final enabled = onPressed != null;
    final content = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        if (icon != null) Icon(icon, size: 18, color: color),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: enabled ? color : AgC.onDisabled,
              decoration: underline ? TextDecoration.underline : null,
              decorationColor: color,
            ),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(widthFactor: expanded ? null : 1, child: content),
          ),
        ),
      ),
    );
  }
}

/// Bouton icône nu (`.ib`) : zone tactile de 44 px, info-bulle et libellé.
class const AgIconButton({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback? onPressed,
  Color? color,
  final double size = 20,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? AgC.text2;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox.square(
            dimension: 44,
            child: Icon(icon, size: size, color: color),
          ),
        ),
      ),
    );
  }
}
