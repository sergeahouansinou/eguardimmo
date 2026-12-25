import 'package:flutter/material.dart';

import 'home_style.dart';

/// Icône d'action d'une publication : zone tactile de 44 px, infobulle,
/// compteur facultatif à côté de l'icône.
class const PostAction({
  super.key,
  required final IconData icon,
  required final String label,
  required final String semanticLabel,
  required final VoidCallback onTap,
  final bool selected = false,
  final int? count,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? PostColors.muted;

  @override
  Widget build(BuildContext context) {
    final shown = count;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: shown == null
            ? semanticLabel
            : '$semanticLabel, $shown ${shown > 1 ? 'favoris' : 'favori'}',
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: HomeLayout.tapTarget,
              minHeight: HomeLayout.tapTarget,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                const SizedBox(width: 2),
                Icon(icon, size: 20, color: color),
                if (shown != null)
                  Text(
                    '$shown',
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                const SizedBox(width: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
