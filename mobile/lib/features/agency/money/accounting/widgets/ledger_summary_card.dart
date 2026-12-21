import 'package:flutter/material.dart';

import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../models/ledger_summary.dart';

/// Synthèse du serveur à la date du jour : dettes locataires, sommes dues
/// aux propriétaires, banque et lignes non lettrées.
class const LedgerSummaryCard({super.key, required final LedgerSummary summary})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final debtors = summary.debtorAccounts;
    final since = summary.unmatchedSince;
    return InfoCard(
      child: RuledColumn(
        children: [
          KeyValueRow(
            label: debtors == 0
                ? 'Dettes des locataires'
                : 'Dettes des locataires ($debtors compte${debtors > 1 ? 's' : ''})',
            value: summary.tenantDebts.text,
          ),
          KeyValueRow(
            label: 'Dû aux propriétaires',
            value: summary.ownerPayable.text,
          ),
          KeyValueRow(label: 'Banque de l’agence', value: summary.bank.text),
          KeyValueRow(
            label: 'Banque, compte de tiers',
            value: summary.trustBank.text,
          ),
          KeyValueRow(
            label: since == null
                ? 'Lignes non lettrées'
                : 'Lignes non lettrées (depuis le ${Formatters.dateLong(since)})',
            value: '${summary.unmatchedCount}',
          ),
        ],
      ),
    );
  }
}
