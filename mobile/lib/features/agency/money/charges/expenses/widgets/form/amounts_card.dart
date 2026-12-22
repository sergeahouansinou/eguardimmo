import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../../../../core/utils/formatters.dart';
import '../../models/expense_draft.dart';
import '../../viewmodels/expense_form_controller.dart';
import 'choice_widgets.dart';
import 'field_inputs.dart';
import 'fieldset.dart';

class const AmountsCard({
  super.key,
  required final ExpenseFormController form,
  required final ExpenseDraftErrors errors,
}) extends StatelessWidget {
  static const _height = 30.0;

  static String symbol(String currency) => Formatters.money(
    0,
    currency: currency,
  ).replaceAll(RegExp(r'[\d\s\u00a0\u202f,.]'), '');

  @override
  Widget build(BuildContext context) {
    final draft = form.draft;
    final decimals = Formatters.decimalsFor(form.currency);
    final unit = symbol(form.currency);
    final placeholder = decimals == 0 ? '0' : '0,00';
    final keyboard = TextInputType.numberWithOptions(decimal: decimals > 0);
    final formatters = [FilteringTextInputFormatter.allow(RegExp(r'[\d\s.,]'))];
    Widget amount(
      TextEditingController controller,
      String label,
      bool invalid,
      void Function(String value) store,
    ) => FieldTextInput(
      controller: controller,
      label: label,
      hint: placeholder,
      invalid: invalid,
      keyboardType: keyboard,
      inputFormatters: formatters,
      height: _height,
      onChanged: (value) => form.edit((_) => store(value)),
    );
    return ExpenseFieldset(
      children: [
        FieldPair(
          leftLabel: 'Montant TTC ($unit)',
          leftRequired: true,
          left: amount(
            form.total,
            'Montant TTC',
            errors.total != null,
            (value) => draft.total = value,
          ),
          rightLabel: 'dont TVA ($unit)',
          right: amount(
            form.tax,
            'dont TVA',
            errors.tax != null,
            (value) => draft.tax = value,
          ),
        ),
        if (errors.total case final message?) _Error(message),
        if (errors.tax case final message?) _Error(message),
        SwitchRow(
          label: 'Charge récupérable auprès du locataire',
          semanticLabel: 'Charge récupérable',
          value: draft.recoverable,
          onChanged: form.setRecoverable,
        ),
        if (draft.recoverable) ...[
          FieldRow(
            label: 'Part récupérable ($unit)',
            required: true,
            error: errors.recoverable,
            child: FieldTextInput(
              controller: form.recoverable,
              label: 'Part récupérable',
              hint: placeholder,
              invalid: errors.recoverable != null,
              keyboardType: keyboard,
              inputFormatters: formatters,
              onChanged: (value) =>
                  form.edit((d) => d.recoverableAmount = value),
            ),
          ),
          FieldStack(
            label: 'Rubrique récupérable',
            required: true,
            bleed: true,
            error: errors.rubric,
            child: ChipScroller(
              children: [
                for (final rubric in form.choices.rubrics)
                  ExpenseChip(
                    label: rubric.label,
                    selected: draft.rubric == rubric.key,
                    onTap: () => form.edit((d) => d.rubric = rubric.key),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class const _Error(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      FormMetrics.inset,
      0,
      FormMetrics.inset,
      8,
    ),
    child: FieldError(text),
  );
}
