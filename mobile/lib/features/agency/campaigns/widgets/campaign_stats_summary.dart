import 'package:flutter/material.dart';

import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/stat_tile.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/campaign_list.dart';

class const CampaignStatsSummary({
  super.key,
  required final CampaignStats stats,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rate = stats.readRatePercent;
    return RuledGroup(
      children: [
        StatTilePair(
          left: StatTile(label: 'Ce mois-ci', value: '${stats.thisMonth}'),
          right: StatTile(
            label: 'Taux de lecture',
            value: rate == null ? '—' : '$rate %',
          ),
        ),
        StatTilePair(
          left: StatTile(label: 'E-mails envoyés', value: '${stats.sentCount}'),
          right: StatTile(
            label: 'Échecs',
            value: '${stats.failures}',
            detail: stats.skippedNoEmail > 0
                ? '${stats.skippedNoEmail} sans adresse e-mail'
                : null,
            detailTone: PillTone.warning,
          ),
        ),
      ],
    );
  }
}
