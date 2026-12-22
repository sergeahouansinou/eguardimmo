import 'package:flutter/material.dart';

import '../../../kit/kit_style.dart';

/// Barre de progression à deux segments (.steps) : fichier, puis résultat.
class const ImportSteps({super.key, required final bool done})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget segment(bool on) => Expanded(
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: on ? KitColors.accent : KitColors.border,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
    return Semantics(
      label: done ? 'Étape 2 sur 2' : 'Étape 1 sur 2',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
        child: Row(spacing: 4, children: [segment(true), segment(done)]),
      ),
    );
  }
}
