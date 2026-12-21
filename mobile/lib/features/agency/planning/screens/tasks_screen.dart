import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/display/list_display_options.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/underline_tabs.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/planning_enums.dart';
import '../models/planning_task.dart';
import '../viewmodels/tasks_viewmodel.dart';
import '../widgets/planning_support.dart';
import '../widgets/task_bulk.dart';
import '../widgets/task_tile.dart';

class const TasksScreen({super.key}) extends StatefulWidget {
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState()
    extends State<TasksScreen>
    with WriteReporting<TasksScreen> {
  Future<void> _create(TasksViewModel viewModel) async {
    final created = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyTaskForm,
    );
    if (created == true) await viewModel.load();
  }

  Future<void> _open(TasksViewModel viewModel, PlanningTask task) async {
    await openTask(context, task.id);
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    final display = context.read<ListDisplayController<PlanningTask>>();
    final canManage = canManagePlanning(context);
    final now = context.read<AppClock>().now();
    final today = DateTime(now.year, now.month, now.day);
    final counts = viewModel.state.dataOrNull?.counts;
    return SubPageScaffold(
      title: 'Tâches',
      fallbackRoute: RouteName.agencyPlanningHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: Icons.calendar_month_outlined,
            tooltip: 'Agenda',
            onPressed: () => Navigator.pushReplacementNamed<Object?, Object?>(
              context,
              RouteName.agencyPlanningHome,
            ),
          ),
          if (canManage)
            AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouvelle tâche',
              onPressed: () => _create(viewModel),
            ),
        ],
      ),
      bottom: UnderlineTabs(
        labels: [
          for (final tab in TaskTab.values)
            counts == null ? tab.label : '${tab.label} (${counts.of(tab)})',
        ],
        selectedIndex: viewModel.tab.index,
        onChanged: (index) => viewModel.selectTab(TaskTab.values[index]),
      ),
      footer: viewModel.selecting
          ? TaskBulkBar(viewModel: viewModel, today: today, report: report)
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (writeError case final message?) InlineMessage(message: message),
          Expanded(
            child: DisplayListView<PlanningTask>(
              controller: display,
              state: viewModel.state.map((list) => list.tasks),
              onRefresh: viewModel.load,
              emptyMessage: 'Aucune tâche dans cet onglet.',
              noMatchMessage: 'Aucune tâche trouvée. Modifiez votre recherche ou vos filtres.',
              itemBuilder: (context, task, mode) => TaskTile(
                task: task,
                today: today,
                selecting: viewModel.selecting,
                selected: viewModel.selected.contains(task.id),
                compact: mode == DisplayMode.compact,
                onTap: () => viewModel.selecting
                    ? viewModel.toggle(task.id)
                    : _open(viewModel, task),
                onLongPress: canManage
                    ? () => viewModel.toggle(task.id)
                    : () {},
                onComplete: () => report(
                  () => viewModel.complete(task),
                  'Tâche marquée comme terminée.',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
