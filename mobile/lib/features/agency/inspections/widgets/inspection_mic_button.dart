import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';

/// Bouton de dictée carré de 40 px (`.ib.bx`) à côté d'un champ de texte.
class const InspectionMicButton({
  super.key,
  required final String tooltip,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      excludeSemantics: true,
      child: Material(
        color: PlancheColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: PlancheColors.border),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          onTap: onPressed,
          child: const SizedBox.square(
            dimension: PlancheLayout.control,
            child: Icon(
              PlancheIcons.mic,
              size: 20,
              color: PlancheColors.accentDark,
            ),
          ),
        ),
      ),
    ),
  );
}

const dictationHint =
    'Touchez le micro du clavier pour dicter ; la saisie vocale se fait au clavier.';
