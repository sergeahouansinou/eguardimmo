import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/reauth/reauth_guard.dart';
import '../../../../../../core/routes/app_routes.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/action_row.dart';
import '../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../../../../../core/widgets/skeleton.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/write_reporting.dart';
import '../../charges_route_names.dart';
import '../../common/viewmodels/charges_choices_viewmodel.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/expense.dart';
import '../models/expense_filter.dart';
import '../models/expense_listing.dart';
import '../viewmodels/expense_register_viewmodel.dart';
import '../widgets/cancel_dialog.dart';
import '../widgets/expense_buttons.dart';
import '../widgets/expense_empty.dart';
import '../widgets/expense_filter_sheet.dart';
import '../widgets/expense_icons.dart';
import '../widgets/expense_list_item.dart';
import '../widgets/expense_search_field.dart';

/// Registre des dépenses : recherche et tri sur la liste reçue, filtres
/// envoyés au serveur.
class const ExpensesScreen({super.key}) extends StatefulWidget {
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState()
    extends State<ExpensesScreen>
    with WriteReporting<ExpensesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(String route, [String? id]) async {
    await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: id == null ? null : ResourceArgs(id),
    );
    if (mounted) await context.read<ExpenseRegisterViewModel>().load();
  }

  Future<void> _filter(ExpenseRegisterViewModel viewModel) async {
    final next = await showExpenseFilters(
      context,
      current: viewModel.filter,
      properties:
          context
              .read<ChargesChoicesViewModel>()
              .state
              .dataOrNull
              ?.properties ??
          const [],
    );
    if (next != null) await viewModel.apply(next);
  }

  Future<void> _reset(ExpenseRegisterViewModel viewModel) async {
    _search.clear();
    await viewModel.apply(ExpenseFilter.none);
  }

  Future<void> _cancel(
    ExpenseRegisterViewModel viewModel,
    Expense expense,
  ) async {
    final choices = context.read<ChargesChoicesViewModel>().state.dataOrNull;
    final category = choices?.categoryLabel(expense.categoryTermId);
    final reason = await askCancelReason(
      context,
      message: expense.posted
          ? 'La dépense « $category » de ${expense.totalGross.text} sera '
                'extournée au grand livre. L’écriture d’origine reste '
                'consultable.'
          : 'La dépense « $category » de ${expense.totalGross.text} sera '
                'annulée. Aucune écriture n’avait été passée.',
      hint: 'Ex. doublon de saisie',
    );
    if (reason == null || !mounted) return;
    await report(
      () => viewModel.cancel(
        expense,
        reason,
        (action) => ReauthGuard.runWrite(context, action),
      ),
      'Dépense annulée',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExpenseRegisterViewModel>();
    final choices = context.chargesChoices;
    final permissions = context.chargesPermissions;
    final p = context.palette;
    final active = viewModel.filter.activeCount;
    return SubPageScaffold(
      title: 'Dépenses',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FilterButton(count: active, onPressed: () => _filter(viewModel)),
          if (permissions.write)
            AppIconButton(
              icon: ExpenseIcons.add,
              tooltip: 'Nouvelle dépense',
              color: p.link,
              onPressed: () => _open(ChargesRoutes.expenseNew),
            ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.sm,
              AppSpacing.screenGutter,
              0,
            ),
            child: ExpenseSearchField(
              controller: _search,
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: AsyncBody<List<Expense>>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.list,
              builder: (context, expenses) {
                final listing = ExpenseListing.build(
                  expenses,
                  choices,
                  search: _search.text,
                  sort: viewModel.filter.sort,
                );
                final narrowed = active > 0 || _search.text.trim().isNotEmpty;
                return RefreshIndicator(
                  onRefresh: viewModel.load,
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.screenGutter),
                    itemCount: listing.items.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _Header(
                          summary: listing.summary,
                          error: writeError,
                          narrowed: narrowed,
                          onReset: () => _reset(viewModel),
                          empty: listing.items.isEmpty
                              ? ExpenseEmpty(
                                  title: narrowed
                                      ? 'Aucune dépense trouvée'
                                      : 'Aucune dépense enregistrée',
                                  message: narrowed
                                      ? 'Modifiez votre recherche ou vos filtres.'
                                      : 'Les dépenses saisies apparaîtront ici.',
                                )
                              : null,
                        );
                      }
                      final expense = listing.items[index - 1];
                      return RuledItem(
                        position: RuledPosition.of(
                          index - 1,
                          listing.items.length,
                        ),
                        child: ExpenseListItem(
                          expense: expense,
                          choices: choices,
                          onOpen: () =>
                              _open(ChargesRoutes.expense, expense.id),
                          onEdit: permissions.write
                              ? () => _open(ChargesRoutes.expense, expense.id)
                              : null,
                          onCancel: permissions.write
                              ? () => _cancel(viewModel, expense)
                              : null,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class const _FilterButton({
  required final int count,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AppIconButton(
          icon: ExpenseIcons.filter,
          tooltip: count == 0
              ? 'Filtrer les dépenses'
              : 'Filtrer les dépenses, $count ${count > 1 ? 'actifs' : 'actif'}',
          color: p.link,
          onPressed: onPressed,
        ),
        if (count > 0)
          Positioned(
            top: 4,
            right: 2,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.primary,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 16,
                  child: Center(
                    child: Text(
                      '$count',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: p.onPrimary,
                        fontSize: 10,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class const _Header({
  required final String summary,
  required final String? error,
  required final bool narrowed,
  required final VoidCallback onReset,
  required final Widget? empty,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null) ...[
          InlineMessage(message: error!),
          const SizedBox(height: AppSpacing.md),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: ActionRow(
            children: [
              Text(
                summary,
                style: theme.bodySmall?.copyWith(
                  color: context.palette.textSubtle,
                ),
              ),
              if (narrowed)
                ExpenseTextAction(
                  label: 'Initialiser le filtre',
                  icon: ExpenseIcons.reset,
                  small: true,
                  onPressed: onReset,
                ),
            ],
          ),
        ),
        ?empty,
      ],
    );
  }
}
