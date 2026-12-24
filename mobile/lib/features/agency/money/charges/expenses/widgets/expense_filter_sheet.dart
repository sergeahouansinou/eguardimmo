import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/action_row.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../common/models/charges_choices.dart';
import '../../common/models/charges_enums.dart';
import '../models/expense_filter.dart';
import 'expense_buttons.dart';
import 'expense_icons.dart';
import 'expense_text.dart';
import 'form/choice_widgets.dart';
import 'form/field_inputs.dart';
import 'form/fieldset.dart';

/// Filtres de la liste. Renvoie le filtre à appliquer, ou le filtre vide
/// quand la personne réinitialise ; null si elle ferme la feuille.
Future<ExpenseFilter?> showExpenseFilters(
  BuildContext context, {
  required ExpenseFilter current,
  required List<PropertyChoice> properties,
}) => showAppSheet<ExpenseFilter>(
  context,
  builder: (_) => _FilterForm(current: current, properties: properties),
);

class const _FilterForm({
  required final ExpenseFilter current,
  required final List<PropertyChoice> properties,
}) extends StatefulWidget {
  @override
  State<_FilterForm> createState() => _FilterFormState();
}

class _FilterFormState() extends State<_FilterForm> {
  late String? _propertyId = widget.current.propertyId;
  late ExpenseStatus? _status = widget.current.status;
  late ExpenseSettlement? _settlement = widget.current.settlement;
  late DateTime? _from = widget.current.from;
  late DateTime? _to = widget.current.to;
  late ExpenseSort _sort = widget.current.sort;

  ExpenseFilter get _filter => ExpenseFilter(
    propertyId: _propertyId,
    status: _status,
    settlement: _settlement,
    from: _from,
    to: _to,
    sort: _sort,
  );

  Widget _chip<T>(T? value, T? current, String label, ValueChanged<T?> set) =>
      ExpenseChip(
        label: label,
        selected: current == value,
        onTap: () => setState(() => set(value)),
      );

  @override
  Widget build(BuildContext context) {
    final inverted = _filter.datesInverted;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        ActionRow(
          children: [
            Semantics(
              header: true,
              child: Text(
                'Filtrer les dépenses',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            ExpenseTextAction(
              label: 'Réinitialiser',
              danger: true,
              small: true,
              onPressed: () => Navigator.of(context).pop(ExpenseFilter.none),
            ),
          ],
        ),
        ExpenseFieldset(
          children: [
            FieldStack(
              label: 'Bien',
              bleed: true,
              child: ChipScroller(
                children: [
                  _chip<String>(
                    null,
                    _propertyId,
                    'Tous les biens',
                    (v) => _propertyId = v,
                  ),
                  for (final property in widget.properties)
                    _chip<String>(
                      property.id,
                      _propertyId,
                      property.name,
                      (v) => _propertyId = v,
                    ),
                ],
              ),
            ),
            FieldStack(
              label: 'Statut',
              child: SegmentedChoice<ExpenseStatus?>(
                options: ExpenseText.statusChoices,
                value: _status,
                onChanged: (value) => setState(() => _status = value),
              ),
            ),
            FieldStack(
              label: 'Règlement',
              bleed: true,
              child: ChipScroller(
                children: [
                  _chip<ExpenseSettlement>(
                    null,
                    _settlement,
                    'Tous',
                    (v) => _settlement = v,
                  ),
                  for (final settlement in ExpenseText.filterSettlements)
                    _chip<ExpenseSettlement>(
                      settlement,
                      _settlement,
                      ExpenseText.settlement(settlement),
                      (v) => _settlement = v,
                    ),
                ],
              ),
            ),
            FieldPair(
              leftLabel: 'Du',
              left: FieldDateInput(
                label: 'Du',
                value: _from,
                invalid: inverted,
                height: FormMetrics.inputHeight - 20,
                onChanged: (value) => setState(() => _from = value),
              ),
              rightLabel: 'Au',
              right: FieldDateInput(
                label: 'Au',
                value: _to,
                invalid: inverted,
                height: FormMetrics.inputHeight - 20,
                onChanged: (value) => setState(() => _to = value),
              ),
            ),
            if (inverted)
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: FormMetrics.inset,
                  vertical: AppSpacing.sm,
                ),
                child: FieldError(
                  'La date de début doit être antérieure à la date de fin.',
                ),
              ),
            FieldStack(
              label: 'Trier par',
              child: SegmentedChoice<ExpenseSort>(
                options: [
                  for (final sort in ExpenseSort.values) (sort, sort.label),
                ],
                value: _sort,
                onChanged: (value) => setState(() => _sort = value),
              ),
            ),
          ],
        ),
        ExpensePrimaryButton(
          label: 'Appliquer les filtres',
          icon: ExpenseIcons.applyFilters,
          onPressed: inverted ? null : () => Navigator.of(context).pop(_filter),
        ),
      ],
    );
  }
}
