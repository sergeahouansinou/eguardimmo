import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/display/display_list_view.dart';
import '../../../../../../core/display/list_display_controller.dart';
import '../../../../../../core/routes/app_routes.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/services/api_exception.dart';
import '../../../../../../core/services/file_rejected_exception.dart';
import '../../../../../../core/services/file_sharer.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/api_error_text.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/underline_tabs.dart';
import '../../charges_route_names.dart';
import '../../common/viewmodels/charges_choices_viewmodel.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/expense_overview.dart';
import '../services/expenses_service.dart';
import '../viewmodels/expenses_overview_viewmodel.dart';
import '../widgets/expense_filter_sheet.dart';
import '../widgets/expense_kpis.dart';
import '../widgets/expense_text.dart';
import '../widgets/expense_tiles.dart';
import '../widgets/export_sheet.dart';
import '../widgets/supplier_invoice_sheet.dart';

class const ExpensesScreen({super.key}) extends StatefulWidget {
  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState() extends State<ExpensesScreen> {
  String? _error;

  Future<void> _filter(ExpensesOverviewViewModel viewModel) async {
    final data = viewModel.state.dataOrNull;
    if (data == null) return;
    final picked = await showExpenseFilters(
      context,
      choices: data.choices,
      current: filtersOf(viewModel.query),
    );
    if (picked == null) return;
    await viewModel.applyFilters(
      propertyId: picked.propertyId,
      categoryId: picked.categoryId,
      settlement: picked.settlement,
      from: picked.from,
      to: picked.to,
    );
  }

  Future<void> _export(ExpensesOverviewViewModel viewModel) async {
    final request = await showExportSheet(
      context,
      properties:
          context
              .read<ChargesChoicesViewModel>()
              .state
              .dataOrNull
              ?.properties ??
          const [],
      today: DateTime.now(),
    );
    if (request == null || !mounted) return;
    setState(() => _error = null);
    final service = context.read<ExpensesService>();
    final sharer = context.read<FileSharer>();
    try {
      final file = await service.exportCsv(
        viewModel.organization,
        from: request.from,
        lastDay: request.lastDay,
        propertyId: request.propertyId,
      );
      await sharer.share(
        file.bytes,
        fileName: file.fileName ?? 'depenses.csv',
        mimeType: 'text/csv',
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = ApiErrorText.of(error));
    } on FileRejectedException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _open(
    ExpensesOverviewViewModel viewModel,
    ExpenseRow row,
  ) async {
    if (row.isSupplierInvoice) {
      await showSupplierInvoice(context, row);
      return;
    }
    await Navigator.pushNamed<Object?>(
      context,
      ChargesRoutes.expense,
      arguments: ResourceArgs(row.id),
    );
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ExpensesOverviewViewModel>();
    final display = context.read<ListDisplayController<ExpenseRow>>();
    final permissions = context.chargesPermissions;
    final data = viewModel.state.dataOrNull;
    final selected = ExpenseText.approvalTabs.indexWhere(
      (tab) => tab.$1 == viewModel.query.tab,
    );
    return SubPageScaffold(
      title: 'Dépenses',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: permissions.write
          ? TextButton(
              onPressed: () async {
                await Navigator.pushNamed<Object?>(
                  context,
                  ChargesRoutes.expenseNew,
                );
                if (mounted) await viewModel.load();
              },
              child: const Text('Ajouter'),
            )
          : null,
      bottom: UnderlineTabs(
        labels: [
          for (final tab in ExpenseText.approvalTabs)
            _tabLabel(data, tab.$1, tab.$2),
        ],
        selectedIndex: selected < 0 ? 0 : selected,
        onChanged: (index) =>
            viewModel.selectTab(ExpenseText.approvalTabs[index].$1),
      ),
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
                if (_error case final message?) InlineMessage(message: message),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppButton(
                      label: viewModel.query.hasFilters
                          ? 'Filtres actifs'
                          : 'Filtrer',
                      style: AppButtonStyle.outline,
                      onPressed: data == null ? null : () => _filter(viewModel),
                    ),
                    AppButton(
                      label: 'Registre complet',
                      style: AppButtonStyle.outline,
                      onPressed: () => Navigator.pushNamed<Object?>(
                        context,
                        ChargesRoutes.expenseRegister,
                      ),
                    ),
                    if (permissions.export)
                      AppButton(
                        label: 'Exporter',
                        style: AppButtonStyle.outline,
                        onPressed: () => _export(viewModel),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: DisplayListView<ExpenseRow>(
              controller: display,
              state: viewModel.state.map((overview) => overview.rows),
              onRefresh: viewModel.load,
              emptyMessage: 'Aucune dépense pour ces critères.',
              header: [if (data != null) ExpenseKpisView(data.kpis)],
              itemBuilder: (context, row, mode) => expenseRowTile(
                context,
                row,
                mode,
                () => _open(viewModel, row),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _tabLabel(ExpensesOverview? data, String key, String label) {
    final count = data?.tabs[key];
    return count == null ? label : '$label ($count)';
  }
}
