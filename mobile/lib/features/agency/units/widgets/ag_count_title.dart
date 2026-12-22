import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

/// Titre de section sans filet qui passe à la ligne aux grandes tailles de
/// texte (le titre du kit déborde à 320 px en texte ×2).
class const AgCountTitle({super.key, required final String title})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 10),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 26),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          header: true,
          child: Text(title, style: AgText.section),
        ),
      ),
    ),
  );
}
