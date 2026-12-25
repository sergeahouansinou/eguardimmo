import 'package:flutter/material.dart';

import 'ag_style.dart';

/// Bouton icône nu de l'en-tête (40 px, rayon 10), info-bulle et libellé
/// d'accessibilité confondus.
class const AgIconAction({
  super.key,
  required final IconData icon,
  required final String tooltip,
  required final VoidCallback? onPressed,
  Color? color,
  final double size = 24,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? AgColors.accent;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onPressed,
        radius: 24,
        child: SizedBox.square(
          dimension: 40,
          child: Center(
            child: Icon(icon, size: size, color: color),
          ),
        ),
      ),
    ),
  );
}

/// Action texte de la barre de titre : petite icône puis libellé souligné.
class const AgTextAction({
  super.key,
  required final String label,
  required final VoidCallback? onPressed,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              if (icon != null)
                Icon(icon, size: 14, color: AgColors.accentDark),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgText.linkSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
