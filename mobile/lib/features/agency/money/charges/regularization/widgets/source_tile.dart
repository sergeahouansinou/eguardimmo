import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../widgets/amount_field.dart';
import '../models/source_expense.dart';

/// Dépense enregistrée proposée comme source d'un poste : case à cocher et,
/// une fois cochée, montant retenu facultatif (par défaut, tout le
/// récupérable).
class const SourceTile({
  super.key,
  required final SourceExpense expense,
  required final String currency,
  required final bool selected,
  required final TextEditingController amount,
  required final ValueChanged<bool> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: selected,
          onChanged: (value) => onChanged(value ?? false),
          title: Text(expense.title),
          subtitle: Text(
            '${Formatters.dateLong(expense.documentOn)} · '
            'récupérable ${expense.recoverableAmount.text} sur '
            '${expense.totalGross.text}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        ),
        if (selected)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xxl,
              bottom: AppSpacing.md,
            ),
            child: AmountField(
              controller: amount,
              currency: currency,
              label: 'Montant retenu (facultatif)',
              required: false,
              maxMinor: expense.recoverableAmount.minor,
            ),
          ),
      ],
    );
  }
}
