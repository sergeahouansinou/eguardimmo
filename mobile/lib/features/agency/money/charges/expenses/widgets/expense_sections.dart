import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/compact_row.dart';
import '../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../../../../../core/widgets/ruled_facts.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_choices.dart';
import '../models/expense_view.dart';
import 'expense_text.dart';

class const ExpenseHeader({
  super.key,
  required final ExpenseView view,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final expense = view.expense;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(expense.title, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          children: [
            Text(expense.totalGross.text, style: theme.textTheme.titleMedium),
            StatusPill(
              label: expense.status.label,
              tone: ExpenseText.statusTone(expense.status),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Bien',
              value: choices?.propertyName(expense.propertyId) ?? 'Bien',
            ),
            if (view.unitReference case final unit?)
              KeyValueRow(label: 'Lot', value: unit),
            KeyValueRow(
              label: 'Catégorie',
              value: choices?.categoryLabel(expense.categoryTermId) ?? '—',
            ),
            KeyValueRow(label: 'Nature', value: expense.kind.label),
            if (expense.reference case final reference?)
              KeyValueRow(label: 'Référence', value: reference),
            KeyValueRow(
              label: 'Date de la pièce',
              value: Formatters.dateLong(expense.documentOn),
            ),
            KeyValueRow(
              label: 'Période de service',
              value: ExpenseText.period(expense.serviceFrom, expense.serviceTo),
            ),
            KeyValueRow(label: 'Règlement', value: expense.settlement.label),
            if (expense.paidOn case final paid?)
              KeyValueRow(label: 'Payée le', value: Formatters.dateLong(paid)),
            if (expense.taxAmount.minor > 0)
              KeyValueRow(label: 'dont TVA', value: expense.taxAmount.text),
            KeyValueRow(
              label: 'Récupérable sur les locataires',
              value: expense.recoverableAmount.text,
            ),
            if (expense.recoverableRubric case final rubric?)
              KeyValueRow(
                label: 'Rubrique',
                value: choices?.rubricLabel(rubric) ?? rubric,
              ),
            KeyValueRow(
              label: 'Écriture comptable',
              value: expense.posted ? 'Passée' : 'Aucune',
            ),
            if (expense.cancelReason case final reason?)
              KeyValueRow(
                label: 'Motif d’annulation',
                value: reason,
                tone: PillTone.danger,
              ),
          ],
        ),
      ],
    );
  }
}

class const ExpenseFiles({
  super.key,
  required final List<String> files,
  required final void Function(String fileId, int position) onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(title: 'Justificatifs (${files.length})'),
      if (files.isEmpty)
        Text(
          'Aucun justificatif joint.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: context.palette.textMuted),
        )
      else
        RuledGroup(
          children: [
            for (var i = 0; i < files.length; i++)
              CompactRow(
                title: 'Justificatif ${i + 1}',
                trailing: 'Ouvrir',
                onTap: () => onOpen(files[i], i + 1),
              ),
          ],
        ),
    ],
  );
}
