import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/bank_account.dart';
import '../models/banking_overview.dart';
import 'banking_common.dart';

/// Synthèse du compte suivi : soldes lus tels que le serveur les calcule.
class const BankingOverviewCard({
  super.key,
  required final BankingOverview overview,
  required final List<BankAccount> accounts,
  required final String? selectedId,
  required final ValueChanged<String?> onSelect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final account = overview.account;
    final active = [
      for (final candidate in accounts)
        if (!candidate.closed) candidate,
    ];
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (active.length > 1) ...[
            ChoiceWrap(
              children: [
                for (final candidate in active)
                  AppChoiceChip(
                    label: candidate.label,
                    selected: (selectedId ?? account?.id) == candidate.id,
                    onSelected: () => onSelect(candidate.id),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (account == null)
            Text(
              'Aucun compte actif : ajoutez un compte pour importer vos relevés.',
              style: Theme.of(context).textTheme.bodyMedium,
            )
          else ...[
            KeyValueRow(
              label: 'Solde bancaire',
              value: overview.bankBalance?.text ?? 'Aucun relevé importé',
              emphasized: overview.bankBalance != null,
            ),
            if (overview.bookBalance != null)
              KeyValueRow(
                label: 'Solde comptable',
                value: overview.bookBalance!.text,
              ),
            if (overview.gap != null)
              KeyValueRow(
                label: 'Écart',
                value: overview.gap!.text,
                tone: overview.gap!.isZero
                    ? PillTone.success
                    : PillTone.warning,
              ),
            KeyValueRow(
              label: 'À pointer',
              value: '${overview.counts.unmatched}',
            ),
            KeyValueRow(
              label: 'Suggestions prêtes',
              value: '${overview.counts.suggested}',
            ),
            if (overview.lastStatement case final statement?)
              KeyValueRow(
                label: 'Dernier relevé',
                value: 'jusqu’au ${dayText(statement.periodTo)}',
              ),
            if (overview.lastReconciledOn case final day?)
              KeyValueRow(label: 'Rapproché le', value: dayText(day)),
          ],
        ],
      ),
    );
  }
}
