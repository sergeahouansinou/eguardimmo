import 'package:flutter/material.dart';

import '../home/home_style.dart';
import 'public_style.dart';

/// Bouton texte de la maquette (`.txt`) : 14 px gras, teinte d'accent foncée,
/// zone tactile de 44 px.
class const PublicTextAction({
  super.key,
  required final String label,
  required final VoidCallback onTap,
  final double fontSize = 14,
  Color? color,
  final TextDecoration? decoration,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? HomeColors.accentDark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: PublicLayout.tapTarget,
            minWidth: PublicLayout.tapTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: fontSize,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                  color: color,
                  decoration: decoration,
                  decorationColor: color,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton en pastille de 40 px : plein (`.btn`) ou texte (`.btn2`).
class const PublicButton({
  super.key,
  required final String label,
  required final VoidCallback onPressed,
  final IconData? icon,
  final bool filled = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final foreground = filled ? HomeColors.onAccent : HomeColors.accentDark;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: PublicLayout.tapTarget),
          child: Center(
            child: Container(
              height: PublicLayout.controlHeight,
              padding: EdgeInsets.symmetric(horizontal: filled ? 16 : 8),
              decoration: BoxDecoration(
                color: filled ? HomeColors.accentFill : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 6,
                children: [
                  if (icon != null) Icon(icon, size: 16, color: foreground),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w600,
                        color: foreground,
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
  }
}

/// Bouton icône nu de 40 px (`.ib`), infobulle et libellé d'accessibilité.
class const PublicIconButton({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback onTap,
  final double size = 18,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? HomeColors.accent;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: SizedBox.square(
            dimension: PublicLayout.tapTarget,
            child: Center(
              child: Icon(icon, size: size, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mention de 12 px en gras, sans fond (`.bd`) ; les mentions successives
/// d'une même ligne se séparent par un point médian.
class const PublicBadge({
  super.key,
  required final String text,
  required final Color color,
  final IconData? icon,
  final bool separated = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        if (separated)
          Text(
            '·',
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: PublicColors.dot,
            ),
          ),
        if (icon != null) Icon(icon, size: 12, color: color),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

/// État vide centré (`.emp`) : pastille d'icône, titre, texte et action.
class const PublicEmpty({
  super.key,
  required final IconData icon,
  required final String title,
  final String? message,
  final String? actionLabel,
  final VoidCallback? onAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Semantics(
        container: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: PublicColors.circle,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 72,
                  child: Icon(icon, size: 32, color: HomeColors.accent),
                ),
              ),
            ),
            Text(title, textAlign: TextAlign.center, style: PublicText.heading),
            if (message != null)
              Text(
                message!,
                textAlign: TextAlign.center,
                style: PublicText.caption,
              ),
            if (actionLabel != null && onAction != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: PublicTextAction(label: actionLabel!, onTap: onAction!),
              ),
          ],
        ),
      ),
    );
  }
}
