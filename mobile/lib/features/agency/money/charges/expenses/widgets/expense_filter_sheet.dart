import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_sheet.dart';
import '../../../widgets/date_field.dart';
import '../../common/models/charges_enums.dart';
import '../../regularization/widgets/select_field.dart';
import '../models/expense_overview.dart';
import '../models/expense_queries.dart';

typedef ExpenseFilters = ({
  String? propertyId,
  String? categoryId,
  ExpenseSettlement? settlement,
  DateTime? from,
  DateTime? to,
});

ExpenseFilters filtersOf(ExpensesQuery query) => (
  propertyId: query.propertyId,
  categoryId: query.categoryId,
  settlement: query.settlement,
  from: query.from,
  to: query.to,
);

Future<ExpenseFilters?> showExpenseFilters(
  BuildContext context, {
  required ExpenseChoices choices,
  required ExpenseFilters current,
}) => showAppSheet<ExpenseFilters>(
  context,
  builder: (_) => _FilterForm(choices: choices, current: current),
);

class const _FilterForm({
  required final ExpenseChoices choices,
  required final ExpenseFilters current,
}) extends StatefulWidget {
  @override
  State<_FilterForm> createState() => _FilterFormState();
}

class _FilterFormState() extends State<_FilterForm> {
  late ExpenseFilters _filters = widget.current;

  @override
  Widget build(BuildContext context) {
    final choices = widget.choices;
    final from = _filters.from;
    final to = _filters.to;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(
            'Filtrer les dépenses',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SelectField<String>(
            label: 'Bien',
            value: _filters.propertyId,
            emptyLabel: 'Tous les biens',
            options: [for (final p in choices.properties) (p.id, p.label)],
            onChanged: (value) => setState(
              () => _filters = (
                propertyId: value,
                categoryId: _filters.categoryId,
                settlement: _filters.settlement,
                from: from,
                to: to,
              ),
            ),
          ),
          SelectField<String>(
            label: 'Catégorie',
            value: _filters.categoryId,
            emptyLabel: 'Toutes les catégories',
            options: [for (final c in choices.categories) (c.id, c.label)],
            onChanged: (value) => setState(
              () => _filters = (
                propertyId: _filters.propertyId,
                categoryId: value,
                settlement: _filters.settlement,
                from: from,
                to: to,
              ),
            ),
          ),
          SelectField<ExpenseSettlement>(
            label: 'Règlement',
            value: _filters.settlement,
            emptyLabel: 'Tous les règlements',
            options: [for (final s in ExpenseSettlement.values) (s, s.label)],
            onChanged: (value) => setState(
              () => _filters = (
                propertyId: _filters.propertyId,
                categoryId: _filters.categoryId,
                settlement: value,
                from: from,
                to: to,
              ),
            ),
          ),
          DateField(
            label: 'Pièces à partir du',
            value: from,
            lastDate: to,
            onChanged: (value) => setState(
              () => _filters = (
                propertyId: _filters.propertyId,
                categoryId: _filters.categoryId,
                settlement: _filters.settlement,
                from: value,
                to: to,
              ),
            ),
          ),
          DateField(
            label: 'Pièces jusqu’au',
            value: to,
            firstDate: from,
            onChanged: (value) => setState(
              () => _filters = (
                propertyId: _filters.propertyId,
                categoryId: _filters.categoryId,
                settlement: _filters.settlement,
                from: from,
                to: value,
              ),
            ),
          ),
          AppButton(
            label: 'Appliquer',
            expanded: true,
            onPressed: () => Navigator.of(context).pop(_filters),
          ),
          AppButton(
            label: 'Réinitialiser',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: () => Navigator.of(context).pop((
              propertyId: null,
              categoryId: null,
              settlement: null,
              from: null,
              to: null,
            )),
          ),
        ],
      ),
    );
  }
}
