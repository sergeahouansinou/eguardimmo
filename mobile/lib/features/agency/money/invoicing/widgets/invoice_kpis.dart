import 'package:flutter/material.dart';

import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_overview.dart';
import 'list_parts.dart';

/// Indicateurs de l'agence calculés par le serveur (jamais recalculés ici) :
/// le facturé est celui du mois courant.
class const InvoiceKpis({super.key, required final InvoiceOverview overview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => KpiStrip(
    cells: [
      KpiCell(label: 'Facturé ce mois', value: overview.invoiced.amount.text),
      KpiCell(
        label: 'Reste dû',
        value: overview.receivable.amount.text,
        tone: PillTone.warning,
      ),
      KpiCell(
        label: 'En retard',
        value: overview.overdue.amount.text,
        tone: PillTone.danger,
      ),
    ],
  );
}
