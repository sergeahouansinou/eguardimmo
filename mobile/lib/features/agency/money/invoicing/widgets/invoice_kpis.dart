import 'package:flutter/material.dart';

import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_overview.dart';

/// Indicateurs de l'agence calculés par le serveur (jamais recalculés ici).
class const InvoiceKpis({super.key, required final InvoiceOverview overview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    String line(InvoiceKpi kpi) =>
        '${kpi.amount.text} (${kpi.count} pièce${kpi.count > 1 ? 's' : ''})';
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(label: 'Facturé ce mois', value: line(overview.invoiced)),
          KeyValueRow(
            label: 'Reste dû',
            value: line(overview.receivable),
            emphasized: true,
          ),
          KeyValueRow(
            label: 'En retard',
            value: line(overview.overdue),
            tone: overview.overdue.count > 0 ? PillTone.danger : null,
          ),
        ],
      ),
    );
  }
}

class const CreditNoteTotals({
  super.key,
  required final InvoiceOverview overview,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InfoCard(
    child: Column(
      children: [
        KeyValueRow(label: 'Avoirs émis', value: '${overview.total}'),
        KeyValueRow(
          label: 'Total crédité TTC',
          value: overview.totalGross.text,
          emphasized: true,
        ),
      ],
    ),
  );
}
