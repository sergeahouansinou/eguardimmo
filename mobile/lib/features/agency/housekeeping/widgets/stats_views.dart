import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';
import '../models/housekeeping_room.dart';

String versusYesterday(int delta) => switch (delta) {
  > 0 => '+$delta vs veille',
  < 0 => '−${-delta} vs veille',
  _ => 'Identique à la veille',
};

String averageDuration(CleaningStats stats) =>
    'Durée moy. : ${stats.averageDurationMinutes == null ? '—' : '${stats.averageDurationMinutes} min'}';

List<PlancheKpi> _kpis(CleaningStats stats, {required String rateLabel}) => [
  PlancheKpi(
    label: 'En attente',
    value: '${stats.countOf(CleaningStatus.pending)}',
    tone: PlancheTone.warning,
    icon: PlancheIcons.clockFill,
  ),
  PlancheKpi(
    label: 'En cours',
    value: '${stats.countOf(CleaningStatus.inProgress)}',
    tone: PlancheTone.info,
    icon: PlancheIcons.refresh,
  ),
  PlancheKpi(
    label: 'Terminé',
    value: '${stats.done}',
    tone: PlancheTone.ok,
    icon: PlancheIcons.checkCircle,
  ),
  PlancheKpi(
    label: rateLabel,
    value: '${stats.completionRate} %',
    icon: PlancheIcons.chartBar,
  ),
];

/// Onglet Stats de « Ménage » : chiffres, progression du jour, tâches par type.
class const MenageStatsView(final CleaningStats stats, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final peak = stats.maxTypeCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        PlancheKpiGrid(items: _kpis(stats, rateLabel: 'Taux complétion')),
        PlancheCard(
          boxed: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Progression du jour',
                      style: PlancheText.t3.copyWith(fontSize: 11),
                    ),
                  ),
                  Text(
                    '${stats.done} / ${stats.total}',
                    style: PlancheText.amount.copyWith(fontSize: 16),
                  ),
                ],
              ),
              PlancheProgress(
                value: stats.completionRate / 100,
                semanticLabel: '${stats.completionRate} % des tâches faites',
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(
                    versusYesterday(stats.doneVersusPreviousDay),
                    style: PlancheText.t2.copyWith(
                      fontWeight: FontWeight.w600,
                      color: stats.doneVersusPreviousDay < 0
                          ? PlancheColors.error
                          : PlancheColors.okDark,
                    ),
                  ),
                  Text(averageDuration(stats), style: PlancheText.t2),
                ],
              ),
            ],
          ),
        ),
        const PlancheSectionHeader(title: 'Tâches par type'),
        PlancheCard(
          boxed: true,
          child: Column(
            spacing: 10,
            children: [
              for (final type in CleaningType.values)
                _TypeBar(
                  type: type,
                  count: stats.byType[type] ?? 0,
                  share: peak == 0 ? 0 : (stats.byType[type] ?? 0) / peak,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _TypeBar({
  required final CleaningType type,
  required final int count,
  required final double share,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${type.label} : $count',
      excludeSemantics: true,
      child: Row(
        spacing: 8,
        children: [
          Flexible(
            flex: 3,
            child: Text(
              type.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: PlancheText.t2.copyWith(color: PlancheColors.text),
            ),
          ),
          Expanded(
            flex: 4,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: 6,
                child: ColoredBox(
                  color: PlancheColors.accentTint,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: share.clamp(0, 1),
                      heightFactor: 1,
                      child: ColoredBox(color: type.color),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 24,
            child: Text(
              '$count',
              textAlign: TextAlign.end,
              style: PlancheText.t1.copyWith(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

/// Onglet Stats d'« Entretiens » : chiffres puis progression du jour.
class const EntretienStatsView(final CleaningStats stats, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        PlancheKpiGrid(items: _kpis(stats, rateLabel: 'Taux de complétion')),
        const PlancheSectionHeader(title: 'Progression du jour'),
        PlancheCard(
          boxed: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      '${stats.done} / ${stats.total} tâches',
                      style: PlancheText.t1,
                    ),
                  ),
                  Flexible(
                    child: PlancheBadge(
                      label: versusYesterday(stats.doneVersusPreviousDay),
                      tone: stats.doneVersusPreviousDay < 0
                          ? PlancheTone.danger
                          : PlancheTone.ok,
                    ),
                  ),
                ],
              ),
              PlancheProgress(
                value: stats.completionRate / 100,
                semanticLabel: '${stats.done} tâches sur ${stats.total}',
              ),
              Text(averageDuration(stats), style: PlancheText.t2),
            ],
          ),
        ),
      ],
    );
  }
}
