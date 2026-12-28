import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../planning/widgets/planning_title.dart';
import '../../shared/planche/planche.dart';
import '../models/maintenance_board.dart';
import '../viewmodels/maintenance_board_viewmodel.dart';
import '../widgets/maintenance_board_lists.dart';
import '../widgets/maintenance_list_header.dart';
import '../widgets/maintenance_stats_grid.dart';

/// Planche 122 : maintenance, chiffres du serveur puis journal, équipements
/// et plans.
class const MaintenanceScreen({super.key}) extends StatelessWidget {
  Future<void> _generate(
    BuildContext context,
    MaintenanceBoardViewModel viewModel,
  ) async {
    final result = await viewModel.generate();
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(
          context,
          viewModel.generated > 0
              ? 'Interventions planifiées générées'
              : 'Aucune intervention à générer',
        );
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Widget _filter(MaintenanceBoardViewModel viewModel) =>
      switch (viewModel.tab) {
        BoardTab.journal => PlancheStatusFilter<JournalFilter>(
          options: [
            for (final filter in JournalFilter.values)
              PlancheFilterOption(value: filter, label: filter.label),
          ],
          selected: viewModel.journalFilter,
          isSet: viewModel.filtered,
          onSelected: viewModel.selectJournal,
        ),
        BoardTab.equipment => PlancheStatusFilter<EquipmentFilter>(
          options: [
            for (final filter in EquipmentFilter.values)
              PlancheFilterOption(value: filter, label: filter.label),
          ],
          selected: viewModel.equipmentFilter,
          isSet: viewModel.filtered,
          onSelected: viewModel.selectEquipment,
        ),
        BoardTab.plans => PlancheStatusFilter<PlanFilter>(
          options: [
            for (final filter in PlanFilter.values)
              PlancheFilterOption(value: filter, label: filter.label),
          ],
          selected: viewModel.planFilter,
          isSet: viewModel.filtered,
          onSelected: viewModel.selectPlans,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<MaintenanceBoardViewModel>();
    final canManage = canManagePlanning(context);
    return PlanchePage(
      header: MaintenanceListHeader(
        onGenerate: canManage
            ? () => unawaited(_generate(context, viewModel))
            : null,
      ),
      filters: PlanningTitle(
        title: 'Maintenance',
        trailing: _filter(viewModel),
        addTooltip: 'Ajouter à la maintenance',
        onAdd: canManage
            ? () => unawaited(
                Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyInterventionNew,
                ).then((_) => viewModel.load()),
              )
            : null,
      ),
      body: PlanningBody<MaintenanceBoard>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, board) {
          final now = context.read<AppClock>().now();
          return RefreshIndicator(
            onRefresh: viewModel.load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 12),
                  sliver: SliverToBoxAdapter(
                    child: MaintenanceStatsGrid(board.overview),
                  ),
                ),
                SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabsDelegate(
                    labels: [for (final tab in BoardTab.values) tab.label],
                    selected: viewModel.tab.index,
                    onChanged: (index) =>
                        viewModel.selectTab(BoardTab.values[index]),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 16),
                  sliver: SliverToBoxAdapter(
                    child: MaintenanceBoardList(
                      viewModel: viewModel,
                      board: board,
                      now: now,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Onglets collés en haut pendant le défilement (`.stk`).
class _TabsDelegate({
  required final List<String> labels,
  required final int selected,
  required final ValueChanged<int> onChanged,
}) extends SliverPersistentHeaderDelegate {
  static const _height = 49.0;

  @override
  double get minExtent => _height;

  @override
  double get maxExtent => _height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => ColoredBox(
    color: PlancheColors.background,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: PlancheTabs(
        labels: labels,
        selectedIndex: selected,
        onChanged: onChanged,
      ),
    ),
  );

  @override
  bool shouldRebuild(_TabsDelegate oldDelegate) => true;
}
