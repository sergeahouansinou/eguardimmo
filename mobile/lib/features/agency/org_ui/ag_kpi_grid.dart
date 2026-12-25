import 'package:flutter/material.dart';

import 'ag_reg.dart';
import 'ag_style.dart';

/// Chiffre clé d'une grille (`.kpi`) : libellé, valeur en 20 px.
class const AgKpi({
  required final String label,
  required final String value,
  Color? color,
}) {
  final Color? _color = color;
  Color get color => _color ?? AgC.text;
}

/// Grille de chiffres sur deux colonnes (`.kg`) : cadre blanc, filets de 1 px
/// entre cellules ; une cellule seule en dernière ligne occupe toute la largeur.
class const AgKpiGrid({super.key, required final List<AgKpi> kpis})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < kpis.length; i += 2) {
      final pair = kpis.skip(i).take(2).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < pair.length; j++) ...[
                if (j > 0)
                  ColoredBox(color: AgC.line, child: const SizedBox(width: 1)),
                Expanded(child: _Cell(kpi: pair[j])),
              ],
            ],
          ),
        ),
      );
    }
    return DecoratedBox(
      decoration: agFrame(color: AgC.line),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: Column(
          spacing: 1,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        ),
      ),
    );
  }
}

class const _Cell({required final AgKpi kpi}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '${kpi.label} : ${kpi.value}',
      excludeSemantics: true,
      child: ColoredBox(
        color: AgC.card,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                kpi.label,
                style: TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w500,
                  color: AgC.muted,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  kpi.value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 20,
                    height: 28 / 20,
                    fontWeight: FontWeight.w600,
                    color: kpi.color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
