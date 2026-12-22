import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/theme/tokens.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../models/expense.dart';
import 'expense_icons.dart';
import 'expense_text.dart';

/// Une dépense du registre : catégorie et statut, bien et bénéficiaire,
/// montant, part récupérable, puis date, règlement et actions.
class const ExpenseListItem({
  super.key,
  required final Expense expense,
  required final ChargesChoices? choices,
  required final VoidCallback onOpen,
  final VoidCallback? onEdit,
  final VoidCallback? onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context).textTheme;
    final cancelled = expense.status == ExpenseStatus.cancelled;
    final recoverable = expense.recoverableAmount;
    final rubric = expense.recoverableRubric;
    final subject = [
      choices?.propertyName(expense.propertyId),
      expense.payeeLabel ?? expense.reference,
    ].whereType<String>().join(' · ');
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md + 2,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: Text(
                    choices?.categoryLabel(expense.categoryTermId) ??
                        'Catégorie',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodySmall?.copyWith(color: p.textSubtle),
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
            Row(
              spacing: AppSpacing.sm - 3,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    ExpenseIcons.property,
                    size: 14,
                    color: p.textSubtle,
                  ),
                ),
                Expanded(
                  child: Text(
                    subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.labelMedium,
                  ),
                ),
              ],
            ),
            Text(
              expense.totalGross.text,
              style: theme.titleLarge?.copyWith(
                fontSize: EgTokens.textValueFontSize,
                fontWeight: FontWeight.w800,
                color: cancelled ? p.textSubtle : p.onPrimarySoft,
                decoration: cancelled ? TextDecoration.lineThrough : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (recoverable.minor > 0)
              Text(
                [
                  'dont ${recoverable.text} récupérable',
                  if (rubric != null) choices?.rubricLabel(rubric) ?? rubric,
                ].join(' · '),
                style: theme.bodySmall?.copyWith(color: p.onSuccessSoft),
              ),
            if (expense.reference case final reference?)
              Text('Réf. $reference', style: theme.bodySmall),
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    ExpenseIcons.calendar,
                    size: 14,
                    color: p.textSubtle,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm - 2),
                Expanded(
                  child: Text(
                    '${Formatters.dateLong(expense.documentOn)} · '
                    '${ExpenseText.settlement(expense.settlement)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.bodySmall?.copyWith(color: p.textSubtle),
                  ),
                ),
                if (!cancelled && onEdit != null)
                  AppIconButton(
                    icon: ExpenseIcons.edit,
                    tooltip: 'Modifier la dépense',
                    color: p.textMuted,
                    onPressed: onEdit,
                  ),
                if (!cancelled && onCancel != null)
                  AppIconButton(
                    icon: ExpenseIcons.cancel,
                    tooltip: 'Annuler la dépense',
                    color: p.onDangerSoft,
                    onPressed: onCancel,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
