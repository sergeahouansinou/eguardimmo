import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/suppliers_home.dart';

/// Onglet Stats : chiffres clés des fournisseurs et des contrats.
class const SuppliersStatsView(final SuppliersHome home, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final total = home.activeTotal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: PlancheLayout.gap,
      children: [
        const PlancheSectionHeader(title: 'Fournisseurs et contrats'),
        PlancheKpiGrid(
          items: [
            PlancheKpi(
              label: 'Fournisseurs actifs',
              value: '${home.activeSuppliers}',
              tone: PlancheTone.ok,
              icon: PlancheIcons.building,
            ),
            PlancheKpi(
              label: 'Contrats actifs',
              value: '${home.activeContracts.length}',
              tone: PlancheTone.info,
              icon: PlancheIcons.document,
            ),
            PlancheKpi(
              label: 'Expirent bientôt',
              value: '${home.expiringSoon}',
              tone: PlancheTone.danger,
              icon: PlancheIcons.clockFill,
            ),
            PlancheKpi(
              label: 'Fournisseurs préférés',
              value: '${home.preferredSuppliers}',
              tone: PlancheTone.warning,
              icon: PlancheIcons.starFill,
            ),
          ],
        ),
        PlancheCard(
          boxed: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text('Montant des contrats actifs', style: PlancheText.t2),
              Text(
                total?.text ?? '—',
                style: PlancheText.amount.copyWith(
                  fontSize: 24,
                  height: 30 / 24,
                ),
              ),
              if (total == null && home.activeContracts.isNotEmpty)
                const Text(
                  'Devises différentes : total indisponible.',
                  style: PlancheText.t3,
                ),
            ],
          ),
        ),
      ],
    );
  }
}
