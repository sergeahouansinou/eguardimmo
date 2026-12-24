import 'package:flutter/material.dart';

import 'ag_badge.dart';
import 'ag_style.dart';

/// Jauge fine de 6 px (`.pg`) : piste teintée, remplissage selon la tonalité.
class const AgMeter({
  super.key,
  required final double ratio,
  required final String semanticLabel,
  final AgTone tone = AgTone.accent,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final fill = switch (tone) {
      AgTone.error => AgC.error,
      AgTone.warn => AgC.warn,
      _ => AgC.accent,
    };
    return Semantics(
      container: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: SizedBox(
            height: 6,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: AgC.accentTint),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: ColoredBox(color: fill),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
