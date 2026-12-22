import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';
import '../viewmodels/housekeeping_overview_viewmodel.dart';
import '../widgets/cleaning_task_cards.dart';
import '../widgets/housekeeping_list_header.dart';
import '../widgets/overview_actions.dart';
import '../widgets/room_widgets.dart';
import '../widgets/stats_views.dart';

/// Planche 112 : ménage, onglets Tâches, Chambres et Stats.
class const MenageScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HousekeepingOverviewViewModel>();
    final canManage = canManagePlanning(context);
    final onTasks = viewModel.tab == HousekeepingTab.tasks;
    return PlanchePage(
      header: HousekeepingListHeader(
        onAdd: canManage && onTasks
            ? () => openCleaningForm(context, viewModel)
            : null,
        onAutoAssign: canManage
            ? () => runAutoAssign(context, viewModel)
            : null,
      ),
      filters: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlancheBigTitle(
            title: 'Ménage',
            trailing: onTasks
                ? PlancheStatusFilter<CleaningStatus?>(
                    options: statusOptions(),
                    selected: viewModel.status,
                    isSet: viewModel.status != null,
                    onSelected: viewModel.selectStatus,
                  )
                : null,
          ),
          PlancheTabs(
            labels: [for (final tab in HousekeepingTab.values) tab.label],
            selectedIndex: viewModel.tab.index,
            onChanged: (index) =>
                viewModel.selectTab(HousekeepingTab.values[index]),
          ),
        ],
      ),
      body: PlanningBody<CleaningOverview>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, overview) => PlancheScroll(
          onRefresh: viewModel.load,
          children: [
            switch (viewModel.tab) {
              HousekeepingTab.tasks => _Tasks(viewModel, overview),
              HousekeepingTab.rooms => _Rooms(viewModel, overview),
              HousekeepingTab.stats => MenageStatsView(overview.stats),
            },
          ],
        ),
      ),
    );
  }
}

class const _Tasks(
  final HousekeepingOverviewViewModel viewModel,
  final CleaningOverview overview,
) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tasks = viewModel.visibleTasks(overview);
    if (tasks.isEmpty) {
      return const PlancheEmpty(
        title: 'Aucune tâche trouvée',
        message: 'Choisissez un autre statut.',
        icon: PlancheIcons.list,
      );
    }
    return PlancheRegister(
      children: [
        for (final task in tasks)
          MenageTaskCard(
            task,
            onTap: () => openCleaningTask(context, viewModel, task.id),
          ),
      ],
    );
  }
}

class const _Rooms(
  final HousekeepingOverviewViewModel viewModel,
  final CleaningOverview overview,
) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rooms = viewModel.visibleRooms(overview);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlancheChipRow(
          chips: [
            for (final condition in RoomCondition.values)
              ConditionPill(
                condition,
                overview.roomCount(condition),
                selected: viewModel.roomFilter == condition,
                onTap: () => viewModel.toggleRoomFilter(condition),
              ),
          ],
        ),
        if (rooms.isEmpty)
          const PlancheEmpty(
            title: 'Aucune chambre',
            message: '',
            icon: PlancheIcons.bed,
          )
        else
          MenageRoomGroups(rooms),
      ],
    );
  }
}
