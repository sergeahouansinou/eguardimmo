import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/tax_rate.dart';
import '../viewmodels/quote_line_input.dart';

class const QuoteLineEditor({
  super.key,
  required final int position,
  required final QuoteLineInput input,
  required final String currency,
  required final List<TaxRateOption> rates,
  required final VoidCallback onChanged,
  final VoidCallback? onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text('Ligne $position', style: theme.textTheme.titleSmall),
        AppTextField(
          label: 'Libellé',
          placeholder: 'Ex. : Remplacement du siphon',
          controller: input.label,
          maxLength: 200,
        ),
        AppTextField(
          label: 'Quantité',
          placeholder: 'Ex. : 2,5',
          controller: input.quantity,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        AppTextField(
          label: 'Unité (facultative)',
          placeholder: 'Ex. : h, m², u',
          controller: input.unit,
          maxLength: 20,
        ),
        AppTextField(
          label: 'Prix unitaire HT ($currency)',
          placeholder: 'Ex. : 45',
          controller: input.price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        Text('TVA', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final rate in rates)
              AppChoiceChip(
                label: rate.label,
                selected: rate.key == input.taxKey,
                onSelected: () {
                  input.taxKey = rate.key;
                  onChanged();
                },
              ),
          ],
        ),
        if (input.problem case final problem?)
          Text(problem, style: TextStyle(color: theme.colorScheme.error)),
        if (onRemove != null)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Supprimer la ligne $position',
              style: AppButtonStyle.ghost,
              onPressed: onRemove,
            ),
          ),
      ],
    );
  }
}
