import 'package:flutter/material.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/ruled_facts.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../models/portfolio.dart';
import '../widgets/agency_cards.dart';

class const LeaseDetailScreen({super.key, required final AgencyLease lease})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final end = lease.endDate;
    return SubPageScaffold(
      title: 'Bail',
      fallbackRoute: RouteName.agencyPortfolio,
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          Text(
            lease.tenantNames.isEmpty
                ? 'Aucun locataire renseigné'
                : lease.tenantNames.join(', '),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.xs),
          StatusPill(label: lease.phase.label, tone: leaseTone(lease.phase)),
          const SizedBox(height: AppSpacing.xl),
          const SectionLabel(title: 'Bail'),
          RuledFacts(
            children: [
              KeyValueRow(label: 'Référence', value: lease.reference),
              if (lease.unitLabel case final unit?)
                KeyValueRow(label: 'Lot', value: unit),
              KeyValueRow(
                label: 'Début',
                value: Formatters.dateLong(lease.startsOn),
              ),
              KeyValueRow(
                label: 'Fin',
                value: end == null
                    ? 'Durée indéterminée'
                    : Formatters.dateLong(end),
              ),
            ],
          ),
          if (lease.tenantNames.length > 1) ...[
            const SizedBox(height: AppSpacing.section),
            const SectionLabel(title: 'Locataires'),
            RuledFacts(
              children: [
                for (final name in lease.tenantNames)
                  KeyValueRow(label: 'Locataire', value: name),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
