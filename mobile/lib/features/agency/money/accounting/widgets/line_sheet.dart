import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../models/accounting_labels.dart';
import '../models/journal_line.dart';

enum LineAction() {
  openEntry,
  openLease,
  toggle,
  unmatch,
}

/// Détail d'une ligne de journal et actions possibles ; le choix est renvoyé
/// à l'écran qui possède la navigation et le lettrage.
Future<LineAction?> showLineSheet(
  BuildContext context, {
  required JournalLine line,
  required bool canMatch,
  required bool selected,
}) => showAppSheet<LineAction>(
  context,
  builder: (_) =>
      _LineSheet(line: line, canMatch: canMatch, selected: selected),
);

class const _LineSheet({
  required final JournalLine line,
  required final bool canMatch,
  required final bool selected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final match = line.match;
    final balance = line.balance;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            line.label,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        KeyValueRow(label: 'Date', value: Formatters.dateLong(line.date)),
        KeyValueRow(
          label: 'Journal',
          value: AccountingLabels.journal(line.journal),
        ),
        KeyValueRow(label: 'Pièce', value: line.reference),
        KeyValueRow(label: 'Compte', value: line.account.title),
        if (line.party case final party?)
          KeyValueRow(label: 'Tiers', value: party.displayName),
        KeyValueRow(
          label: line.isDebit ? 'Débit' : 'Crédit',
          value: line.amount.text,
        ),
        if (balance != null) KeyValueRow(label: 'Solde', value: balance.text),
        KeyValueRow(
          label: 'Lettrage',
          value: match == null ? 'Non lettrée' : match.code,
        ),
        if (line.isReversal)
          const KeyValueRow(label: 'Nature', value: 'Contre-passation'),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          label: 'Voir l’écriture',
          expanded: true,
          onPressed: () => Navigator.of(context).pop(LineAction.openEntry),
        ),
        if (line.leaseId != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Situation du bail',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(LineAction.openLease),
          ),
        ],
        if (canMatch && match == null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: selected
                ? 'Retirer de la sélection'
                : 'Sélectionner pour lettrer',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(LineAction.toggle),
          ),
        ],
        if (canMatch && match != null) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Délettrer (${match.code})',
            style: AppButtonStyle.danger,
            expanded: true,
            onPressed: () => Navigator.of(context).pop(LineAction.unmatch),
          ),
        ],
      ],
    );
  }
}
