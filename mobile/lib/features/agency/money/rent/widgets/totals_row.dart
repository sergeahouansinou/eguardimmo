import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../models/installment_query.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';

class const TotalsRow({super.key, required final InstallmentTotals totals})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    String text(int minor) =>
        Formatters.money(minor, currency: totals.currency);
    return Row(
      spacing: 6,
      children: [
        Stat3(label: 'Facturé', value: text(totals.billed)),
        Stat3(
          label: 'Encaissé',
          value: text(totals.collected),
          tone: RegTone.success,
        ),
        Stat3(
          label: 'Impayés',
          value: text(totals.unpaid),
          tone: RegTone.danger,
        ),
      ],
    );
  }
}
