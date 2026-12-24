import 'package:flutter/material.dart';

import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';

/// Titre de section dont l'intitulé se tronque au lieu de déborder à grande
/// taille de texte (le titre du kit ne rétrécit pas).
class const StockSectionTitle({
  super.key,
  required final String title,
  final bool rule = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 26),
    child: Row(
      spacing: 12,
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AgText.section,
            ),
          ),
        ),
        if (rule) const Expanded(child: AgHairline()),
      ],
    ),
  );
}
