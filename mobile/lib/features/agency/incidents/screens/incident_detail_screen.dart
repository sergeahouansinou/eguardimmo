import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_dialogs.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/incident.dart';
import '../viewmodels/incident_detail_viewmodel.dart';
import '../widgets/corrective_task_sheet.dart';
import '../widgets/incident_detail_sections.dart';
import '../widgets/incident_sheets.dart';

/// Planche 116 : fiche d'un incident, élément concerné et tâches correctives.
class const IncidentDetailScreen({super.key}) extends StatelessWidget {
  void _report(BuildContext context, WriteResult result, String success) {
    if (!context.mounted) return;
    switch (result) {
      case WriteDone():
        showPlancheToast(context, success);
      case WriteRefused(:final message):
        showPlancheToast(context, message, error: true);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _actions(
    BuildContext context,
    IncidentDetailViewModel viewModel,
    IncidentDetail detail,
  ) async {
    final action = await showIncidentActions(context);
    if (action == null || !context.mounted) return;
    switch (action) {
      case IncidentAction.status:
        await _changeStatus(context, viewModel, detail.incident);
      case IncidentAction.intervention:
        await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyInterventionNew,
        );
      case IncidentAction.task:
        await _createTask(context, viewModel, detail.incident);
      case IncidentAction.delete:
        await _delete(context, viewModel);
    }
  }

  Future<void> _changeStatus(
    BuildContext context,
    IncidentDetailViewModel viewModel,
    Incident incident,
  ) async {
    final status = await showIncidentStatusSheet(context, incident.status);
    if (status == null || !context.mounted) return;
    final result = await viewModel.changeStatus(status);
    if (!context.mounted) return;
    _report(context, result, 'Incident : ${status.label}');
  }

  Future<void> _createTask(
    BuildContext context,
    IncidentDetailViewModel viewModel,
    Incident incident,
  ) async {
    final now = context.read<AppClock>().now();
    final created = await showCorrectiveTaskSheet(
      context,
      initialTitle: incident.elementLabel,
      initialDue: DateTime(now.year, now.month, now.day + 7),
      loadMembers: viewModel.members,
      submit: viewModel.createTask,
    );
    if (created == true && context.mounted) {
      showPlancheToast(context, 'Tâche créée avec succès');
    }
  }

  Future<void> _delete(
    BuildContext context,
    IncidentDetailViewModel viewModel,
  ) async {
    final confirmed = await confirmPlanning(
      context,
      message: 'Supprimer cet incident ? Cette action est irréversible.',
      confirmLabel: 'Oui, supprimer',
      icon: PlancheIcons.warning,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.delete();
    if (!context.mounted) return;
    _report(context, result, 'Incident supprimé');
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<IncidentDetailViewModel>();
    final canManage = canManagePlanning(context);
    final detail = viewModel.state.dataOrNull;
    return PlanchePage(
      header: PlancheDetailHeader(
        title: 'Détail de l’incident',
        actions: [
          if (canManage && detail != null && !viewModel.deleted) ...[
            PlancheHeaderAction(
              icon: PlancheIcons.plus,
              tooltip: 'Créer une tâche corrective',
              accent: true,
              onPressed: () =>
                  unawaited(_createTask(context, viewModel, detail.incident)),
            ),
            PlancheHeaderAction(
              icon: PlancheIcons.moreVertical,
              tooltip: 'Actions',
              onPressed: () => unawaited(_actions(context, viewModel, detail)),
            ),
          ],
        ],
      ),
      body: viewModel.deleted
          ? PlancheScroll(
              children: [
                PlancheEmpty(
                  title: 'Incident supprimé',
                  message: 'Cet incident ne figure plus dans la liste.',
                  icon: PlancheIcons.trash,
                  action: PlancheTextButton(
                    label: 'Retour aux incidents',
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            )
          : PlanningBody<IncidentDetail>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.detail,
              builder: (context, detail) => PlancheScroll(
                onRefresh: viewModel.load,
                children: [
                  IncidentSummary(detail),
                  const PlancheSectionHeader(title: 'Élément concerné'),
                  IncidentElementCard(detail.incident),
                  PlancheSectionHeader(
                    title: 'Tâches correctives',
                    rule: detail.tasks.isEmpty,
                    trailing: Text(
                      '${detail.tasks.length}',
                      style: PlancheText.t3,
                    ),
                  ),
                  IncidentTasks(
                    tasks: detail.tasks,
                    onOpen: (task) => unawaited(openTask(context, task.id)),
                  ),
                ],
              ),
            ),
    );
  }
}
