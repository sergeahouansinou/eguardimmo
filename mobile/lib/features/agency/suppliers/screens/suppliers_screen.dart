import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/supplier_directory.dart';
import '../viewmodels/suppliers_viewmodel.dart';
import '../widgets/supplier_card.dart';

class const SuppliersScreen({super.key}) extends StatelessWidget {
  static String emptyMessage(SupplierFilter filter) => switch (filter) {
    SupplierFilter.all => 'Aucun prestataire enregistré.',
    SupplierFilter.active => 'Aucun prestataire actif.',
    SupplierFilter.suspended => 'Aucun prestataire suspendu.',
    SupplierFilter.archived => 'Aucun prestataire archivé.',
  };

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SuppliersViewModel>();
    final access = context.watch<AgencyAccessViewModel>();
    final display = context.read<ListDisplayController<SupplierRow>>();
    final canWrite = access.state.dataOrNull?.maintenanceWrite ?? false;
    final directory = viewModel.state.dataOrNull;

    Future<void> open(String route, {Object? arguments}) async {
      await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
      if (context.mounted) await viewModel.load();
    }

    return SubPageScaffold(
      title: 'Prestataires',
      fallbackRoute: RouteName.agencyHome,
      action: canWrite
          ? AppButton(
              label: 'Nouveau',
              style: AppButtonStyle.ghost,
              onPressed: () => open(RouteName.agencySupplierForm),
            )
          : null,
      bottom: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final filter in SupplierFilter.values)
                  AppChoiceChip(
                    label: filter.label,
                    selected: filter == viewModel.filter,
                    onSelected: () => viewModel.select(filter),
                  ),
              ],
            ),
            if (directory != null && directory.usedTrades.isNotEmpty)
              ChipRow(
                children: [
                  AppChoiceChip(
                    label: 'Tous les métiers',
                    selected: viewModel.tradeId == null,
                    onSelected: () => viewModel.selectTrade(null),
                  ),
                  for (final term in directory.usedTrades)
                    AppChoiceChip(
                      label: term.label,
                      selected: viewModel.tradeId == term.id,
                      onSelected: () => viewModel.selectTrade(term.id),
                    ),
                ],
              ),
          ],
        ),
      ),
      body: DisplayListView<SupplierRow>(
        controller: display,
        state: viewModel.rows,
        onRefresh: viewModel.load,
        emptyMessage: emptyMessage(viewModel.filter),
        noMatchMessage: 'Aucun prestataire ne correspond à ces critères.',
        itemBuilder: (context, row, mode) => SupplierRowTile(
          row: row,
          mode: mode,
          onTap: () => open(
            RouteName.agencySupplier,
            arguments: ResourceArgs(row.profile.id),
          ),
        ),
      ),
    );
  }
}
