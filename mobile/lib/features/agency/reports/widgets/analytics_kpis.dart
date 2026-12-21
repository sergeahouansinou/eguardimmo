import 'package:flutter/material.dart';

import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/stat_tile.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/analytics_models.dart';
import 'analytics_format.dart';

class const AnalyticsKpiCards({
  super.key,
  required final AgencyAnalytics analytics,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final kpis = analytics.kpis;
    final change = kpis.rentCollectedChangeBp;
    final days = kpis.reletting.averageDays;
    return RuledItem(
      position: RuledPosition.only,
      child: RuledColumn(
        children: [
          StatTilePair(
            left: StatTile(
              label: 'Loyers encaissés',
              value: kpis.rentCollected.text,
              detail: change == null
                  ? 'Pas de période précédente'
                  : '${AnalyticsFormat.signedPercent(change)} sur un an',
              detailTone: change == null
                  ? PillTone.neutral
                  : change < 0
                  ? PillTone.danger
                  : PillTone.success,
            ),
            right: StatTile(
              label: 'Dépenses des mandants',
              value: kpis.expenses.text,
              detail: kpis.expenseRatioBp == null
                  ? 'Aucun loyer encaissé'
                  : '${AnalyticsFormat.percent(kpis.expenseRatioBp!)} des loyers',
            ),
          ),
          StatTilePair(
            left: StatTile(
              label: 'Taux de recouvrement',
              value: kpis.collectionRateBp == null
                  ? '—'
                  : AnalyticsFormat.percent(kpis.collectionRateBp!),
              detail: kpis.collectionRateBp == null ? 'Rien d’appelé' : null,
            ),
            right: StatTile(
              label: 'Impayés',
              value: kpis.outstanding.text,
              detailTone: kpis.outstanding.isZero
                  ? PillTone.success
                  : PillTone.danger,
              detail: kpis.outstanding.isZero ? 'Aucun impayé' : 'À ce jour',
            ),
          ),
          StatTilePair(
            left: StatTile(
              label: 'Délai de relocation',
              value: days == null ? '—' : AnalyticsFormat.days(days),
              detail: kpis.reletting.count == 0
                  ? 'Aucune relocation'
                  : '${kpis.reletting.count} relocation${kpis.reletting.count > 1 ? 's' : ''}',
            ),
            right: StatTile(
              label: 'Lots sous mandat',
              value: '${analytics.occupancy.units}',
              detail: analytics.occupancy.rateBp == null
                  ? null
                  : '${AnalyticsFormat.percent(analytics.occupancy.rateBp!)} occupés',
            ),
          ),
        ],
      ),
    );
  }
}
