import 'package:flutter/material.dart';

import 'planche_style.dart';

/// Icône de ligne `.ico` : 24 px, glyphe de 20 px nu (aucun fond), teinte
/// ok / wa / er / in / gr.
class const PlancheIconTile({
  super.key,
  required final IconData icon,
  final PlancheTone tone = PlancheTone.info,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 24,
        child: Center(child: Icon(icon, size: 20, color: tone.color)),
      ),
    );
  }
}
