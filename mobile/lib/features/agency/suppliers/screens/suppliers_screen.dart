import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../contracts/contracts_route_names.dart';
import '../../contracts/widgets/contract_card.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_list_header.dart';
import '../../shared/planche/planche.dart';
import '../models/suppliers_home.dart';
import '../viewmodels/suppliers_viewmodel.dart';
import '../widgets/supplier_create_sheet.dart';
import '../widgets/supplier_feedback.dart';
import '../widgets/supplier_row.dart';
import '../widgets/suppliers_stats_view.dart';

/// Planche 127 : fournisseurs et contrats de l'agence, filtre de statut,
/// recherche et chiffres clés.
class const SuppliersScreen({super.key}) extends StatefulWidget {
  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState() extends State<SuppliersScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(
    SuppliersViewModel viewModel,
    String route, {
    Object? arguments,
  }) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) unawaited(viewModel.load());
  }

  Future<void> _create(SuppliersViewModel viewModel) async {
    final choice = await showSupplierCreateSheet(context);
    if (choice == null || !mounted) return;
    await _open(viewModel, switch (choice) {
      SupplierCreation.supplier => RouteName.agencySupplierForm,
      SupplierCreation.contract => ContractRoutes.form,
    });
  }

  Widget _statusFilter(SuppliersViewModel viewModel) => switch (viewModel.tab) {
    SuppliersTab.suppliers => PlancheStatusFilter<SupplierFilter>(
      options: [
        for (final filter in SupplierFilter.values)
          PlancheFilterOption(value: filter, label: filter.label),
      ],
      selected: viewModel.supplierFilter,
      isSet: viewModel.supplierFilter != SupplierFilter.all,
      onSelected: viewModel.selectSupplierFilter,
    ),
    _ => PlancheStatusFilter<ContractFilter>(
      options: [
        for (final filter in ContractFilter.values)
          PlancheFilterOption(value: filter, label: filter.label),
      ],
      selected: viewModel.contractFilter,
      isSet: viewModel.contractFilter != ContractFilter.all,
      onSelected: viewModel.selectContractFilter,
    ),
  };

  Widget _list(SuppliersViewModel viewModel, SuppliersHome home) {
    if (viewModel.tab == SuppliersTab.contracts) {
      final contracts = viewModel.contracts(home);
      return PlancheScroll(
        onRefresh: viewModel.load,
        children: [
          if (contracts.isEmpty)
            const PlancheEmpty(
              title: 'Aucun contrat trouvé',
              message: 'Modifiez votre recherche ou le filtre de statut.',
              icon: PlancheIcons.document,
            )
          else
            PlancheRegister(
              children: [
                for (final contract in contracts)
                  ContractCard(
                    contract,
                    onTap: () => unawaited(
                      _open(
                        viewModel,
                        ContractRoutes.detail,
                        arguments: ResourceArgs(contract.id),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      );
    }
    final suppliers = viewModel.suppliers(home);
    return PlancheScroll(
      onRefresh: viewModel.load,
      children: [
        if (suppliers.isEmpty)
          const PlancheEmpty(
            title: 'Aucun fournisseur trouvé',
            message: 'Modifiez votre recherche ou le filtre de statut.',
            icon: PlancheIcons.building,
          )
        else
          PlancheRegister(
            children: [
              for (final supplier in suppliers)
                SupplierRow(
                  supplier,
                  trades: home.trades(supplier),
                  firstTrade: home.firstTrade(supplier),
                  onTap: () => unawaited(
                    _open(
                      viewModel,
                      RouteName.agencySupplier,
                      arguments: ResourceArgs(supplier.id),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<SuppliersViewModel>();
    final canWrite = canWriteSuppliers(context);
    final onStats = viewModel.tab == SuppliersTab.stats;
    return PlanchePage(
      header: PlanningListHeader(
        addTooltip: 'Créer',
        onAdd: canWrite && !onStats
            ? () => unawaited(_create(viewModel))
            : null,
      ),
      filters: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlancheBigTitle(
            title: 'Fournisseurs et contrats',
            size: PlancheTitleSize.extraLarge,
            trailing: onStats ? null : _statusFilter(viewModel),
          ),
          PlancheTabs(
            labels: [for (final tab in SuppliersTab.values) tab.label],
            selectedIndex: viewModel.tab.index,
            onChanged: (index) {
              viewModel.selectTab(SuppliersTab.values[index]);
              _search.clear();
            },
          ),
          if (!onStats)
            PlancheFilterZone(
              children: [
                PlancheSearchField(
                  controller: _search,
                  hint: viewModel.tab == SuppliersTab.suppliers
                      ? 'Rechercher un fournisseur…'
                      : 'Rechercher un contrat…',
                  semanticLabel: viewModel.tab == SuppliersTab.suppliers
                      ? 'Rechercher un fournisseur'
                      : 'Rechercher un contrat',
                  onChanged: viewModel.search,
                ),
              ],
            ),
        ],
      ),
      body: PlanningBody<SuppliersHome>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, home) => onStats
            ? PlancheScroll(
                onRefresh: viewModel.load,
                children: [SuppliersStatsView(home)],
              )
            : _list(viewModel, home),
      ),
    );
  }
}
