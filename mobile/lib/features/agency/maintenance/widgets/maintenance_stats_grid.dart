import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/maintenance_board.dart';

String averageText(double? days) {
  if (days == null) return '—';
  final text = days == days.roundToDouble()
      ? days.toStringAsFixed(0)
      : days.toStringAsFixed(1).replaceAll('.', ',');
  return '$text j';
}

/// Six chiffres du serveur sur deux rangées de trois cellules blanches
/// séparées par un filet (`.g3`).
class const MaintenanceStatsGrid(
  final MaintenanceOverview overview, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cells = [
      ('${overview.equipmentTotal}', 'Équipements'),
      ('${overview.operational}', 'Opérationnels'),
      ('${overview.needsMaintenance}', 'À maintenir'),
      ('${overview.plansOverdue}', 'Plans en retard'),
      ('${overview.interventionsThisMonth}', 'Interventions ce mois'),
      (averageText(overview.averageDays), 'Durée moyenne'),
    ];
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(PlancheLayout.radius),
          border: Border.all(color: PlancheColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(PlancheLayout.radius - 1),
          child: ColoredBox(
            color: PlancheColors.line,
            child: Column(
              spacing: 1,
              children: [
                for (var row = 0; row < 2; row++)
                  IntrinsicHeight(
                    child: Row(
                      spacing: 1,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var col = 0; col < 3; col++)
                          Expanded(child: _Cell(cells[row * 3 + col])),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Cell(final (String, String) cell) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${cell.$2} : ${cell.$1}',
    excludeSemantics: true,
    child: ColoredBox(
      color: PlancheColors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 3,
          children: [
            Text(
              cell.$1,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                height: 24 / 18,
                fontWeight: FontWeight.w600,
                color: PlancheColors.text,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              cell.$2,
              style: const TextStyle(
                fontSize: 11,
                height: 13 / 11,
                color: PlancheColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
