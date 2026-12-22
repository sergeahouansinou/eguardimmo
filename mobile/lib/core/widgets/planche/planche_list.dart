import 'package:flutter/material.dart';

import 'planche_frame.dart';
import 'planche_style.dart';

/// Liste « Registre » `.lst` : un cadre fin blanc (--bx, rayon 14), un filet
/// entre chaque ligne. `framed: false` retire le cadre (liste dans une carte
/// ou une feuille déjà cadrée).
class const PlancheList({
  super.key,
  required final List<Widget> children,
  final bool framed = true,
  final double radius = PlancheLayout.cardRadius,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0)
            const ExcludeSemantics(
              child: SizedBox(
                height: 1,
                child: ColoredBox(color: PlancheColors.line),
              ),
            ),
          children[i],
        ],
      ],
    );
    if (!framed) return column;
    return PlancheFrame(radius: radius, child: column);
  }
}
