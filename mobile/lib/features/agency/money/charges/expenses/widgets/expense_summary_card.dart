import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../models/expense_view.dart';
import 'expense_icons.dart';
import 'expense_text.dart';
import 'form/fieldset.dart';

/// Fiche d'une dépense : catégorie et statut, puis une ligne par information
/// que le serveur donne.
class const ExpenseSummaryCard({
  super.key,
  required final ExpenseView view,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final expense = view.expense;
    final unit = view.unitReference;
    final property = choices?.propertyName(expense.propertyId) ?? 'Bien';
    final rows = <_Line>[
      _Line(
        ExpenseIcons.property,
        'Bien',
        unit == null ? property : '$property · $unit',
      ),
      _Line(
        ExpenseIcons.person,
        'Bénéficiaire',
        expense.payeeLabel ?? expense.reference ?? '—',
      ),
      _Line(
        ExpenseIcons.amount,
        'Montant TTC',
        expense.totalGross.text,
        tone: p.onSuccessSoft,
      ),
      _Line(
        ExpenseIcons.calendar,
        'Pièce du',
        Formatters.dateLong(expense.documentOn),
      ),
      _Line(
        ExpenseIcons.payment,
        'Règlement',
        ExpenseText.settlement(expense.settlement),
      ),
      _Line(
        ExpenseIcons.ledger,
        'Écriture',
        expense.posted ? 'Passée au grand livre' : 'Aucune écriture',
      ),
      if (expense.status == ExpenseStatus.cancelled &&
          expense.cancelReason != null)
        _Line(ExpenseIcons.cancel, 'Motif', expense.cancelReason!),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(FormMetrics.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(FormMetrics.inset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      choices?.categoryLabel(expense.categoryTermId) ??
                          'Dépense',
                      style: theme.titleMedium,
                    ),
                  ),
                ),
                Flexible(
                  child: StatusPill(
                    label: expense.status.label,
                    tone: ExpenseText.statusTone(expense.status),
                  ),
                ),
              ],
            ),
            for (final line in rows) line,
          ],
        ),
      ),
    );
  }
}

class const _Line(
  final IconData icon,
  final String label,
  final String value, {
  final Color? tone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 16, color: p.textSubtle)),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.bodySmall?.copyWith(color: p.textSubtle),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.labelMedium?.copyWith(
                color: tone,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
