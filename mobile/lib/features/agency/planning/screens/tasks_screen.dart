import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/api_exception.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../../shared/planche/planche.dart';
import '../models/planning_enums.dart';
import '../models/planning_member.dart';
import '../models/planning_task.dart';
import '../viewmodels/tasks_viewmodel.dart';
import '../widgets/planning_body.dart';
import '../widgets/planning_list_header.dart';
import '../widgets/planning_support.dart';
import '../widgets/planning_title.dart';
import '../widgets/task_card.dart';
import '../widgets/task_sheets.dart';

class const TasksScreen({super.key}) extends StatefulWidget {
  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState() extends State<TasksScreen> {
  static const _searchDelay = Duration(milliseconds: 350);

  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(TasksViewModel viewModel, String text) {
    _debounce?.cancel();
    _debounce = Timer(_searchDelay, () => unawaited(viewModel.setQuery(text)));
  }

  void _report(WriteResult result, String done) {
    switch (result) {
      case WriteDone():
        showPlancheToast(context, done);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _create(TasksViewModel viewModel) async {
    await Navigator.pushNamed<Object?>(context, RouteName.agencyTaskForm);
    if (mounted) unawaited(viewModel.load());
  }

  Future<void> _open(TasksViewModel viewModel, PlanningTask task) async {
    await openTask(context, task.id);
    if (mounted) unawaited(viewModel.load());
  }

  Future<void> _postpone(TasksViewModel viewModel) async {
    final count = viewModel.selected.length;
    final date = await showPostponeSheet(context, count);
    if (date == null || !mounted) return;
    _report(
      await viewModel.postponeSelected(date),
      '$count tâche(s) reportée(s)',
    );
  }

  Future<void> _assign(TasksViewModel viewModel) async {
    final count = viewModel.selected.length;
    final List<PlanningMember> members;
    try {
      members = await viewModel.assignableMembers();
    } on Exception catch (error) {
      if (!mounted) return;
      showPlancheToast(
        context,
        error is ApiException
            ? ApiErrorText.of(error)
            : AsyncViewModel.genericFailure,
        error: true,
      );
      return;
    }
    if (!mounted) return;
    final picked = await showAssignSheet(context, count, members);
    if (picked == null || !mounted) return;
    _report(
      await viewModel.assignSelected(picked),
      '$count tâche(s) assignée(s)',
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    final canWrite = canManagePlanning(context);
    final today = context.read<AppClock>().now();
    final picks = viewModel.selected;
    final bulk = viewModel.selecting && picks.isNotEmpty;
    return PlanchePage(
      header: const PlanningListHeader(),
      filters: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlanningTitle(
            title: 'Tâches',
            addTooltip: 'Nouvelle tâche',
            onAdd: canWrite ? () => unawaited(_create(viewModel)) : null,
            trailing: _TaskFilterSelect(viewModel),
          ),
          PlancheFilterZone(
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: PlancheSearchField(
                      controller: _search,
                      hint: 'Rechercher une tâche…',
                      semanticLabel: 'Rechercher une tâche',
                      onChanged: (text) => _onSearch(viewModel, text),
                      onSubmitted: (text) =>
                          unawaited(viewModel.setQuery(text)),
                    ),
                  ),
                  if (canWrite)
                    _SelectToggle(
                      on: viewModel.selecting,
                      onTap: viewModel.toggleSelecting,
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
      body: PlanningBody<List<PlanningTask>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, tasks) => PlancheScroll(
          hasDock: bulk,
          onRefresh: viewModel.load,
          children: [
            if (tasks.isEmpty)
              const PlancheEmpty(
                title: 'Aucune tâche trouvée',
                message: 'Modifiez votre recherche ou vos filtres.',
                icon: PlancheIcons.checkCircle,
              )
            else
              PlancheRegister(
                children: [
                  for (final task in tasks)
                    TaskCard(
                      key: ValueKey(task.id),
                      task: task,
                      today: today,
                      selecting: viewModel.selecting,
                      picked: picks.contains(task.id),
                      onOpen: () => unawaited(_open(viewModel, task)),
                      onPick: () => viewModel.toggle(task.id),
                      onQuickDone: task.isOpen && canWrite
                          ? () async => _report(
                              await viewModel.complete(task),
                              'Tâche marquée comme terminée',
                            )
                          : null,
                    ),
                ],
              ),
          ],
        ),
      ),
      dock: bulk
          ? Row(
              spacing: 8,
              children: [
                Expanded(
                  child: PlancheButton(
                    label: 'Terminer (${picks.length})',
                    onPressed: viewModel.busy
                        ? null
                        : () async => _report(
                            await viewModel.completeSelected(),
                            '${picks.length} tâche(s) terminée(s)',
                          ),
                  ),
                ),
                Expanded(
                  child: PlancheOutlineButton(
                    label: 'Reporter',
                    onPressed: () => unawaited(_postpone(viewModel)),
                  ),
                ),
                Expanded(
                  child: PlancheOutlineButton(
                    label: 'Assigner',
                    onPressed: () => unawaited(_assign(viewModel)),
                  ),
                ),
              ],
            )
          : null,
    );
  }
}

class const _TaskFilterSelect(final TasksViewModel viewModel)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final mine = viewModel.mineOnly;
    return PlancheStatusFilter<TaskFilter?>(
      options: [
        for (final filter in TaskFilter.values)
          PlancheFilterOption(
            value: filter,
            label: mine && filter == viewModel.filter
                ? '${filter.label} · moi'
                : filter.label,
          ),
        PlancheFilterOption(
          value: null,
          label: mine ? 'Toutes les personnes' : 'Mes tâches',
        ),
      ],
      selected: viewModel.filter,
      isSet: mine || viewModel.filter != TaskFilter.all,
      onSelected: (filter) => unawaited(
        filter == null
            ? viewModel.setMineOnly(value: !mine)
            : viewModel.setFilter(filter),
      ),
    );
  }
}

class const _SelectToggle({
  required final bool on,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: on,
      label: 'Sélectionner plusieurs tâches',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: on ? PlancheColors.accentTint : PlancheColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: PlancheColors.border),
          ),
          child: Icon(
            PlancheIcons.checkCircle,
            size: 22,
            color: PlancheColors.accent,
          ),
        ),
      ),
    );
  }
}
