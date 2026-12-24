import 'package:flutter/material.dart';

import '../../spaces/formatting/sp_dates.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/owner_mandate.dart';
import '../models/property_month.dart';
import 'owner_icons.dart';
import 'owner_text.dart';

/// Onglet « Loyers » : un bloc par mois publié, net, encaissé et honoraires.
class const PropertyRents({
  super.key,
  required final List<PropertyMonth> months,
  required final DateTime currentMonth,
  final MandateTerms? terms,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final fees = terms == null
        ? 'Honoraires'
        : 'Honoraires (${feeText(terms!)})';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        if (months.isEmpty)
          const NoteLine(
            icon: OwnerIcons.note,
            text: 'Aucun loyer publié pour ce bien sur les mois précédents.',
          )
        else
          RegGroup(
            children: [
              for (final month in months)
                _MonthCard(month: month, feesLabel: fees),
            ],
          ),
        NoteLine(
          icon: OwnerIcons.note,
          text:
              '${SpDates.monthYear(currentMonth)} sera ajouté à la publication du relevé.',
        ),
      ],
    );
  }
}

class const _MonthCard({
  required final PropertyMonth month,
  required final String feesLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final amounts = month.amounts;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        spacing: 6,
        children: [
          Row(
            spacing: 8,
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  SpDates.monthYear(month.month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SpText.strong,
                ),
              ),
              Expanded(
                flex: 2,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(amounts.net.text, style: SpText.amount),
                ),
              ),
            ],
          ),
          KvLine(
            label: 'Loyer encaissé',
            value: amounts.collected.text,
            strong: false,
          ),
          KvLine(
            label: feesLabel,
            value: signedLoss(amounts.fees),
            valueColor: amounts.fees.isZero ? null : HomeColors.error,
            strong: false,
          ),
          if (!amounts.works.isZero)
            KvLine(
              label: 'Travaux imputés',
              value: signedLoss(amounts.works),
              valueColor: HomeColors.error,
              strong: false,
            ),
        ],
      ),
    );
  }
}
