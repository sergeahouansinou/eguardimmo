import 'package:flutter/material.dart';

import 'planche_style.dart';

/// Filet `.hr` (1 px, marge de 2 px) ; `light` donne le filet de liste.
class const PlancheDivider({super.key, final bool light = false})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 1,
          child: ColoredBox(
            color: light ? PlancheColors.line : PlancheColors.border,
          ),
        ),
      ),
    );
  }
}
