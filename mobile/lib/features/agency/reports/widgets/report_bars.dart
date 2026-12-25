import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../org_ui/ag_style.dart';
import '../models/report_figures.dart';

/// Histogramme de 96 px (`.bars`) : une colonne par mois ou par tranche,
/// libellé dessous. La hauteur est relative à la plus grande valeur ; la bande
/// du libellé grandit avec la taille de texte.
class const ReportBars({
  super.key,
  required final List<FigureBar> bars,
  required final String label,
}) extends StatelessWidget {
  static const _barMax = 73.0;
  static const _labelLine = 14.0;
  static const _gap = 6.0;

  static (Color, Color) _colors(BarShade shade) => switch (shade) {
    BarShade.accent => (const Color(0xFF7FB8C7), AgC.accent),
    BarShade.light => (AgC.accentTint, const Color(0xFF7FB8C7)),
    BarShade.mid => (
      EgBrightness.pick(const Color(0xFFBFD8DF), EgTokens.darkBorderToggle),
      const Color(0xFF7FB8C7),
    ),
    BarShade.danger => (AgC.dangerLine, AgC.error),
  };

  @override
  Widget build(BuildContext context) {
    final summary = bars.map((bar) => bar.label).join(', ');
    final labelHeight = MediaQuery.textScalerOf(context).scale(_labelLine);
    final height = _barMax + 3 + _gap + labelHeight;
    return Semantics(
      image: true,
      label: '$label : $summary',
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 5,
            children: [
              for (final bar in bars)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    spacing: _gap,
                    children: [
                      Container(
                        height: 3 + bar.ratio.clamp(0.0, 1.0) * _barMax,
                        decoration: BoxDecoration(
                          color: _colors(bar.shade).$1,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(2),
                          ),
                          border: Border(
                            bottom: BorderSide(
                              color: _colors(bar.shade).$2,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(bar.label, maxLines: 1, style: AgText.tiny),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
