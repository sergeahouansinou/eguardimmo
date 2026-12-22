import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_spacing.dart';
import '../../models/expense_draft.dart';
import '../../viewmodels/expense_form_controller.dart';
import 'field_inputs.dart';
import 'fieldset.dart';

class const DatesCard({
  super.key,
  required final ExpenseFormController form,
  required final ExpenseDraftErrors errors,
}) extends StatelessWidget {
  static const _dateHeight = 30.0;

  @override
  Widget build(BuildContext context) {
    final draft = form.draft;
    final today = form.today;
    final paidInvalid = errors.paidOn != null;
    final documentInvalid = errors.documentOn != null;
    final periodInvalid = errors.period != null;
    Widget error(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        FormMetrics.inset,
        0,
        FormMetrics.inset,
        AppSpacing.sm,
      ),
      child: FieldError(text),
    );
    return ExpenseFieldset(
      children: [
        FieldPair(
          leftLabel: 'Date de la pièce',
          leftRequired: true,
          left: FieldDateInput(
            label: 'Date de la pièce',
            value: draft.documentOn,
            invalid: documentInvalid,
            height: _dateHeight,
            lastDate: today,
            onChanged: (value) => form.edit((d) => d.documentOn = value),
          ),
          rightLabel: 'Payée le',
          right: FieldDateInput(
            label: 'Payée le',
            value: draft.paidOn,
            invalid: paidInvalid,
            height: _dateHeight,
            lastDate: today,
            onChanged: (value) => form.edit((d) => d.paidOn = value),
          ),
        ),
        if (errors.documentOn case final message?) error(message),
        if (errors.paidOn case final message?) error(message),
        FieldPair(
          leftLabel: 'Service du',
          leftRequired: true,
          left: FieldDateInput(
            label: 'Service du',
            value: draft.serviceFrom,
            invalid: periodInvalid,
            height: _dateHeight,
            onChanged: (value) => form.edit((d) => d.serviceFrom = value),
          ),
          rightLabel: 'au',
          rightRequired: true,
          right: FieldDateInput(
            label: 'Service jusqu’au',
            value: draft.serviceTo,
            invalid: periodInvalid,
            height: _dateHeight,
            onChanged: (value) => form.edit((d) => d.serviceTo = value),
          ),
        ),
        if (errors.period case final message?) error(message),
      ],
    );
  }
}
