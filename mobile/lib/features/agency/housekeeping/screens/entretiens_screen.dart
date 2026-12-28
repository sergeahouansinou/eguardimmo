import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_support.dart';
import '../../planning/widgets/planning_title.dart';
import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';
import '../viewmodels/housekeeping_overview_viewmodel.dart';
import '../widgets/cleaning_task_cards.dart';
import '../widgets/housekeeping_list_header.dart';
import '../widgets/overview_actions.dart';
import '../widgets/room_widgets.dart';
import '../widgets/stats_views.dart';

/// Planche 118 : entretiens, mêmes tâches que le ménage avec recherche.
class const EntretiensScreen({super.key}) extends StatefulWidget {
  @override
  State<EntretiensScreen> createState() => _EntretiensScreenState();
}

class _EntretiensScreenState() extends State<EntretiensScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<HousekeepingOverviewViewModel>();
    final canManage = canManagePlanning(context);
    final onTasks = viewModel.tab == HousekeepingTab.tasks;
    return PlanchePage(
      header: HousekeepingListHeader(
        onAutoAssign: canManage
            ? () => runAutoAssign(context, viewModel)
            : null,
      ),
      filters: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlanningTitle(
            title: 'Entretiens',
            addTooltip: 'Nouvelle tâche d’entretien',
            onAdd: canManage && onTasks
                ? () => openCleaningForm(context, viewModel)
                : null,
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
          if (onTasks)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              child: PlancheSearchField(
                controller: _search,
                hint: 'Logement, assigné, référence…',
                semanticLabel: 'Rechercher une tâche',
                onChanged: viewModel.setSearch,
              ),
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
              HousekeepingTab.rooms => EntretienRoomGroups(overview.rooms),
              HousekeepingTab.stats => EntretienStatsView(overview.stats),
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
        message: 'Changez de filtre ou planifiez un entretien.',
        icon: PlancheIcons.home,
      );
    }
    return PlancheRegister(
      children: [
        for (final task in tasks)
          EntretienTaskCard(
            task,
            onTap: () => openCleaningTask(context, viewModel, task.id),
          ),
      ],
    );
  }
}
