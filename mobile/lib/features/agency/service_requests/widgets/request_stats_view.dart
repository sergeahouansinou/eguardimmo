import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import '../../shared/planche/planche.dart';
import '../models/request_stats.dart';

String _days(double value) {
  final text = NumberFormat('0.#', Formatters.locale).format(value);
  return '$text ${value < 2 ? 'jour' : 'jours'}';
}

String _requests(int count) => '$count ${count > 1 ? 'demandes' : 'demande'}';

/// Onglet Stats : chiffres clés, délai moyen, mois en cours et répartition.
class const RequestStatsView(final RequestStats stats, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final delta = stats.thisMonth - stats.previousMonth;
    final base = stats.thisMonth > stats.previousMonth
        ? stats.thisMonth
        : stats.previousMonth;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        PlancheKpiGrid(
          items: [
            PlancheKpi(
              label: 'Signalées',
              value: '${stats.reported}',
              tone: PlancheTone.warning,
            ),
            PlancheKpi(
              label: 'En cours',
              value: '${stats.inProgress}',
              tone: PlancheTone.info,
            ),
            PlancheKpi(
              label: 'Terminées',
              value: '${stats.completed}',
              tone: PlancheTone.ok,
            ),
            PlancheKpi(
              label: 'Taux de résolution',
              value: stats.resolutionRate == null
                  ? '—'
                  : '${stats.resolutionRate} %',
              tone: PlancheTone.ok,
            ),
          ],
        ),
        PlancheCard(
          boxed: true,
          child: Row(
            spacing: 10,
            children: [
              const Icon(
                PlancheIcons.timer,
                size: 20,
                color: PlancheColors.accent,
              ),
              Expanded(
                child: Text('Temps moyen de résolution', style: PlancheText.t1),
              ),
              Flexible(
                child: Text(
                  stats.averageDays == null ? '—' : _days(stats.averageDays!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlancheText.amount.copyWith(fontSize: 18),
                ),
              ),
            ],
          ),
        ),
        PlancheCard(
          boxed: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 10,
                children: [
                  const Icon(
                    PlancheIcons.chartBar,
                    size: 20,
                    color: PlancheColors.accent,
                  ),
                  Expanded(
                    child: Text(
                      'Ce mois · ${_requests(stats.thisMonth)}',
                      style: PlancheText.t1,
                    ),
                  ),
                  if (delta != 0)
                    PlancheBadge(
                      label: delta > 0 ? '+$delta' : '$delta',
                      tone: PlancheTone.warning,
                    ),
                ],
              ),
              Text(
                'Mois précédent · ${_requests(stats.previousMonth)}',
                style: PlancheText.t3,
              ),
              PlancheProgress(
                value: base == 0 ? 0 : stats.thisMonth / base,
                semanticLabel:
                    '${stats.thisMonth} demandes ce mois, ${stats.previousMonth} le mois précédent',
              ),
            ],
          ),
        ),
        if (stats.byNature.isNotEmpty) ...[
          const PlancheSectionHeader(title: 'Par nature'),
          PlancheRegister(
            children: [
              for (final nature in stats.byNature)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          nature.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PlancheText.t1,
                        ),
                      ),
                      Text('${nature.count}', style: PlancheText.t2),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
