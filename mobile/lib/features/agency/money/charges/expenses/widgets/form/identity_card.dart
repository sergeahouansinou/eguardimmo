import 'package:flutter/material.dart';

import '../../../common/models/charges_enums.dart';
import '../../models/expense_draft.dart';
import '../../viewmodels/expense_form_controller.dart';
import '../expense_text.dart';
import 'choice_widgets.dart';
import 'field_inputs.dart';
import 'fieldset.dart';

class const KindCard({super.key, required final ExpenseFormController form})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExpenseFieldset(
    children: [
      FieldStack(
        label: 'Nature de la pièce',
        child: SegmentedChoice<ExpenseKind>(
          options: [
            for (final kind in ExpenseKind.values)
              (kind, ExpenseText.kind(kind)),
          ],
          value: form.draft.kind,
          onChanged: form.setKind,
        ),
      ),
    ],
  );
}

class const IdentityCard({
  super.key,
  required final ExpenseFormController form,
  required final ExpenseDraftErrors errors,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = form.draft;
    final categories = draft.isStatement
        ? [?form.statementCategory]
        : form.paymentCategories;
    return ExpenseFieldset(
      children: [
        FieldStack(
          label: 'Bien',
          required: true,
          bleed: true,
          error: errors.property,
          child: ChipScroller(
            children: [
              for (final property in form.choices.properties)
                ExpenseChip(
                  label: property.name,
                  selected: draft.propertyId == property.id,
                  onTap: () => form.chooseProperty(property.id),
                ),
            ],
          ),
        ),
        if (draft.isStatement)
          FieldStack(
            label: 'Lot',
            required: true,
            bleed: true,
            error: errors.unit ?? form.unitsError,
            hint: draft.propertyId == null
                ? 'Choisissez d’abord le bien.'
                : form.units.isEmpty && form.unitsError == null
                ? 'Aucun lot enregistré pour ce bien.'
                : null,
            child: ChipScroller(
              children: [
                for (final unit in form.units)
                  ExpenseChip(
                    label: unit.reference,
                    selected: draft.unitId == unit.id,
                    onTap: () => form.edit((d) => d.unitId = unit.id),
                  ),
              ],
            ),
          ),
        FieldStack(
          label: 'Type de dépense',
          required: true,
          bleed: true,
          error: errors.category,
          child: ChipScroller(
            children: [
              for (final category in categories)
                ExpenseChip(
                  label: category.label,
                  selected: draft.categoryId == category.id,
                  onTap: draft.isStatement
                      ? null
                      : () => form.edit((d) => d.categoryId = category.id),
                ),
            ],
          ),
        ),
        FieldRow(
          label: 'Bénéficiaire',
          required: true,
          error: errors.payee,
          child: FieldTextInput(
            controller: form.payee,
            label: 'Bénéficiaire',
            hint: 'Ex. Plomberie Lecoq',
            invalid: errors.payee != null,
            maxLength: 120,
            onChanged: (value) => form.edit((d) => d.payee = value),
          ),
        ),
        if (form.detailsOpen)
          FieldRow(
            label: 'Référence de la pièce',
            child: FieldTextInput(
              controller: form.reference,
              label: 'Référence de la pièce',
              hint: 'N° de facture',
              maxLength: 64,
              onChanged: (value) => form.edit((d) => d.reference = value),
            ),
          ),
      ],
    );
  }
}
