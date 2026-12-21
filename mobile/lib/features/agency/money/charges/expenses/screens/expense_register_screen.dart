import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/display/display_list_view.dart';
import '../../../../../../core/display/list_display_controller.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../money_route_names.dart';
import '../../charges_route_names.dart';
import '../../common/models/charges_enums.dart';
import '../../common/widgets/charges_org_page.dart';
import '../../regularization/widgets/select_field.dart';
import '../models/expense.dart';
import '../viewmodels/expense_register_viewmodel.dart';
import '../widgets/expense_tiles.dart';

/// Registre complet : toutes les dépenses du serveur, annulées comprises,
/// filtrées côté serveur par statut, règlement et bien.
class const ExpenseRegisterScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExpenseRegisterViewModel>();
    final display = context.read<ListDisplayController<Expense>>();
    final choices = context.chargesChoices;
    final query = viewModel.query;
    return SubPageScaffold(
      title: 'Registre des dépenses',
      fallbackRoute: MoneyRoutes.expenses,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.md,
              AppSpacing.screenGutter,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                if (choices != null && choices.properties.length > 1)
                  SelectField<String>(
                    label: 'Bien',
                    value: query.propertyId,
                    emptyLabel: 'Tous les biens',
                    options: [
                      for (final p in choices.properties) (p.id, p.name),
                    ],
                    onChanged: (value) => viewModel.apply(
                      query.copyWith(
                        propertyId: value,
                        clearProperty: value == null,
                      ),
                    ),
                  ),
                SelectField<ExpenseSettlement>(
                  label: 'Règlement',
                  value: query.settlement,
                  emptyLabel: 'Tous les règlements',
                  options: [
                    for (final s in ExpenseSettlement.values) (s, s.label),
                  ],
                  onChanged: (value) => viewModel.apply(
                    query.copyWith(
                      settlement: value,
                      clearSettlement: value == null,
                    ),
                  ),
                ),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppChoiceChip(
                      label: 'Tous les statuts',
                      selected: query.status == null,
                      onSelected: () =>
                          viewModel.apply(query.copyWith(clearStatus: true)),
                    ),
                    for (final status in ExpenseStatus.values)
                      AppChoiceChip(
                        label: status.label,
                        selected: query.status == status,
                        onSelected: () =>
                            viewModel.apply(query.copyWith(status: status)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: DisplayListView<Expense>(
              controller: display,
              state: viewModel.state,
              onRefresh: viewModel.load,
              emptyMessage: 'Aucune dépense pour ces critères.',
              itemBuilder: (context, expense, mode) =>
                  expenseTile(context, expense, choices, mode, () async {
                    await Navigator.pushNamed<Object?>(
                      context,
                      ChargesRoutes.expense,
                      arguments: ResourceArgs(expense.id),
                    );
                    if (context.mounted) await viewModel.load();
                  }),
            ),
          ),
        ],
      ),
    );
  }
}
