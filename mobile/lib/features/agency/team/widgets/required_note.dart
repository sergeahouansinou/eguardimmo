import 'package:flutter/material.dart';

import '../../org_ui/ag_style.dart';

/// Reste à saisir, à gauche du pied flottant (`.xleft`).
class const RequiredNote({super.key, required final int missing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$missing',
          style: const TextStyle(
            fontSize: 15,
            height: 18 / 15,
            fontWeight: FontWeight.w600,
            color: AgC.text,
          ),
        ),
        Text(missing > 1 ? 'champs requis' : 'champ requis'),
      ],
    );
  }
}
