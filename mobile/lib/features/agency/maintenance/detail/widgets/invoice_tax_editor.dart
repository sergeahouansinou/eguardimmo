import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/form_sheet.dart';
import '../models/tax_rate.dart';
import '../viewmodels/invoice_tax_input.dart';

class const InvoiceTaxEditor({
  super.key,
  required final int position,
  required final InvoiceTaxInput input,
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
        Text('Taux $position', style: theme.textTheme.titleSmall),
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
        AppTextField(
          label: 'Base HT ($currency)',
          placeholder: 'Ex. : 100',
          controller: input.base,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        AppTextField(
          label: 'TVA ($currency)',
          placeholder: 'Ex. : 20',
          controller: input.tax,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            AppButton(
              label: 'Calculer la TVA',
              style: AppButtonStyle.ghost,
              onPressed: () {
                input.fillTax(currency, rates);
                onChanged();
              },
            ),
            if (onRemove != null)
              AppButton(
                label: 'Supprimer le taux $position',
                style: AppButtonStyle.ghost,
                onPressed: onRemove,
              ),
          ],
        ),
        if (input.problem case final problem?)
          Text(problem, style: TextStyle(color: theme.colorScheme.error)),
      ],
    );
  }
}
