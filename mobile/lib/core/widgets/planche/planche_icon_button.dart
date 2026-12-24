import 'package:flutter/material.dart';

import 'planche_style.dart';
import 'planche_tappable.dart';

enum PlancheIconTone() {
  neutral,
  accent,
  ok,
  danger,
}

/// Bouton icône nu `.ib` : 40 px visibles, 44 px tactiles, infobulle et
/// libellé d'accessibilité obligatoires. `boxed` donne le carré blanc cerclé
/// des boutons accolés à une recherche.
class const PlancheIconButton({
  super.key,
  required final IconData icon,
  required final String label,
  required final VoidCallback? onPressed,
  final PlancheIconTone tone = PlancheIconTone.neutral,
  final double iconSize = 20,
  final bool boxed = false,
}) extends StatelessWidget {
  Color get _color => boxed
      ? PlancheColors.accentDark
      : switch (tone) {
          PlancheIconTone.neutral => PlancheColors.text2,
          PlancheIconTone.accent => PlancheColors.accent,
          PlancheIconTone.ok => PlancheColors.okDark,
          PlancheIconTone.danger => PlancheColors.error,
        };

  @override
  Widget build(BuildContext context) {
    return PlancheTappable(
      onTap: onPressed,
      tooltip: label,
      semanticLabel: label,
      builder: (context, pressed) => Opacity(
        opacity: onPressed == null ? .45 : (pressed ? .6 : 1),
        child: Container(
          width: PlancheLayout.controlHeight,
          height: PlancheLayout.controlHeight,
          alignment: Alignment.center,
          decoration: boxed
              ? BoxDecoration(
                  color: PlancheColors.white,
                  borderRadius: BorderRadius.circular(
                    PlancheLayout.fieldRadius,
                  ),
                  border: Border.all(color: PlancheColors.box),
                )
              : null,
          child: Icon(icon, size: iconSize, color: _color),
        ),
      ),
    );
  }
}
