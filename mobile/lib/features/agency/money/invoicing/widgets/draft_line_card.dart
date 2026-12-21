import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../widgets/amount_field.dart';
import 'draft_form_controller.dart';
import 'picker_field.dart';

/// Une ligne du brouillon : nature, désignation, quantité, prix HT et TVA.
/// Le net affiché est indicatif ; le serveur recalcule tous les montants.
class const DraftLineCard({
  super.key,
  required final int index,
  required final DraftFormController form,
  required final bool removable,
}) extends StatelessWidget {
  String _key(String field) => 'lines.$index.$field';

  Future<void> _pickTerm(BuildContext context) async {
    final id = await showChoiceSheet<String>(
      context,
      title: 'Nature de la ligne',
      selected: form.lines[index].itemTermId,
      choices: [
        for (final term in form.context.itemTerms) (term.label, term.id),
      ],
    );
    if (id != null) {
      form.lines[index].itemTermId = id;
      form.touch();
    }
  }

  Future<void> _pickRate(BuildContext context) async {
    final rates = form.context.taxRates;
    final current = form.lines[index].taxRate;
    final key = await showChoiceSheet<String>(
      context,
      title: 'Taux de TVA',
      selected: current?.key,
      choices: [for (final rate in rates) (rate.label, rate.key)],
    );
    if (key != null) {
      form.lines[index].taxRate = rates.firstWhere((rate) => rate.key == key);
      form.touch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final line = form.lines[index];
    final theme = Theme.of(context);
    final net = form.previewNet(line);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ligne ${index + 1}',
                  style: theme.textTheme.labelLarge,
                ),
              ),
              if (removable)
                AppButton(
                  label: 'Supprimer',
                  style: AppButtonStyle.ghost,
                  onPressed: () => form.removeLine(index),
                ),
            ],
          ),
          PickerField(
            label: 'Nature',
            placeholder: 'Choisir la nature',
            value: form.termLabel(line.itemTermId),
            errorText: form.errorFor(_key('item_term_id')),
            onTap: () => _pickTerm(context),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Désignation',
            placeholder: 'Ex. Honoraires de gestion — janvier',
            controller: line.description,
            maxLength: 500,
            textInputAction: TextInputAction.next,
            errorText: form.errorFor(_key('description')),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Quantité',
            placeholder: 'Ex. 1 ou 1,5',
            controller: line.quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            errorText: form.errorFor(_key('quantity_milli')),
          ),
          const SizedBox(height: AppSpacing.md),
          AmountField(
            controller: line.price,
            currency: form.context.currency,
            label: 'Prix unitaire HT',
            errorText: form.errorFor(_key('unit_price')),
          ),
          const SizedBox(height: AppSpacing.md),
          PickerField(
            label: 'TVA',
            placeholder: 'Choisir le taux',
            value: line.taxRate?.label,
            errorText:
                form.errorFor(_key('tax_rate_key')) ??
                form.errorFor(_key('tax_category')),
            onTap: () => _pickRate(context),
          ),
          if (net != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Net HT de la ligne (indicatif) : ${net.text}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
