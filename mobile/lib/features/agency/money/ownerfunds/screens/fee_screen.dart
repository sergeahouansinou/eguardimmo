import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../models/fee_statement.dart';
import '../models/support.dart';

class const FeeScreen({
  super.key,
  required final FeeStatement fee,
  required final String name,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SubPageScaffold(
    title: 'Honoraires',
    fallbackRoute: MoneyRoutes.fees,
    body: ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(label: 'Mandant', value: name),
              KeyValueRow(label: 'Mois', value: monthLabel(fee.month)),
              KeyValueRow(label: 'Barème', value: fee.kind.label),
              if (fee.rateText != null)
                KeyValueRow(label: 'Taux', value: fee.rateText!),
              if (fee.minimumApplied)
                const KeyValueRow(
                  label: 'Minimum de perception',
                  value: 'Appliqué',
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Base de calcul'),
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(label: 'Loyers', value: fee.baseRent.text),
              KeyValueRow(label: 'Charges', value: fee.baseCharges.text),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Honoraires'),
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(label: 'Hors taxes', value: fee.net.text),
              KeyValueRow(label: 'Taxe', value: fee.tax.text),
              KeyValueRow(
                label: 'Total TTC',
                value: fee.total.text,
                emphasized: true,
              ),
              KeyValueRow(label: 'Reporté (HT)', value: fee.carriedNet.text),
              KeyValueRow(
                label: 'Facture',
                value: fee.invoiceId == null ? 'Non émise' : 'Émise',
              ),
              if (fee.creditNoteId != null)
                const KeyValueRow(label: 'Avoir', value: 'Émis'),
            ],
          ),
        ),
      ],
    ),
  );
}
