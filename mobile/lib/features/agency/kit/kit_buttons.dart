import 'package:flutter/material.dart';

import 'kit_style.dart';

/// Bouton plein de la maquette (.btn) : capsule de 40 px, 14 px, gras.
class const KitButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool expanded = false,
  final bool busy = false,
  final bool danger = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final fill = danger ? KitColors.errorFill : KitColors.accentFill;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        if (busy)
          const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: KitColors.onAccent,
            ),
          )
        else if (icon != null)
          Icon(icon, size: 18, color: KitColors.onAccent),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w600,
              color: KitColors.onAccent,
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
      child: Material(
        color: enabled ? fill : KitColors.disabledFill,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: 40,
              minWidth: expanded ? double.infinity : 0,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                widthFactor: expanded ? null : 1,
                child: enabled
                    ? content
                    : DefaultTextStyle.merge(
                        style: TextStyle(color: KitColors.disabledText),
                        child: content,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton texte de la maquette (.txt, .btn2) : sans fond, couleur d'accent.
class const KitTextButton({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
  final bool small = false,
  Color? color,
  final bool busy = false,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.accentDark;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final tone = enabled ? color : KitColors.disabledText;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: enabled ? onPressed : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: small ? 32 : 40),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: small ? 4 : 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                if (busy)
                  SizedBox.square(
                    dimension: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tone,
                    ),
                  )
                else if (icon != null)
                  Icon(icon, size: small ? 16 : 18, color: tone),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: small ? 13 : 14,
                      height: 18 / 14,
                      fontWeight: FontWeight.w600,
                      color: tone,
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

/// Bouton icône nu de la barre d'en-tête (.ib) : 40 px, info-bulle comprise.
class const KitIconButton({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback? onPressed,
  Color? color,
  final double size = 22,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? KitColors.accent;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: Icon(icon, size: size, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
