import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/stat_tile.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/listings_page.dart';

class const ListingKpiStrip({super.key, required final ListingKpis kpis})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        0,
      ),
      child: RuledGroup(
        children: [
          StatTilePair(
            left: StatTile(label: 'Publiées', value: '${kpis.published}'),
            right: StatTile(label: 'Brouillons', value: '${kpis.drafts}'),
          ),
          StatTilePair(
            left: StatTile(
              label: 'Demandes ce mois-ci',
              value: '${kpis.leadsThisMonth}',
            ),
            right: StatTile(
              label: 'Demandes nouvelles',
              value: '${kpis.leadsNew}',
              detail: kpis.leadsNew > 0 ? 'À traiter' : null,
              detailTone: PillTone.warning,
            ),
          ),
        ],
      ),
    );
  }
}
