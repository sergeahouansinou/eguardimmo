import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_dialogs.dart';
import '../../planning/widgets/planning_support.dart';
import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';
import '../models/housekeeping_task.dart';
import '../services/housekeeping_service.dart';
import '../viewmodels/cleaning_task_viewmodel.dart';
import '../widgets/task_detail_sections.dart';

typedef _Step = ({
  TaskAction action,
  String question,
  String toast,
  IconData icon,
  bool destructive,
});

const _start = (
  action: TaskAction.start,
  question: 'Démarrer cette tâche ?',
  toast: 'Statut mis à jour',
  icon: PlancheIcons.checkCircle,
  destructive: false,
);
const _complete = (
  action: TaskAction.complete,
  question: 'Marquer cette tâche comme terminée ?',
  toast: 'Statut mis à jour',
  icon: PlancheIcons.checkCircle,
  destructive: false,
);
const _inspect = (
  action: TaskAction.inspect,
  question: 'Valider l’inspection de cette tâche ?',
  toast: 'Inspection validée',
  icon: PlancheIcons.sealFill,
  destructive: false,
);
const _reopen = (
  action: TaskAction.reopen,
  question: 'Réouvrir cette tâche (inspection non conforme) ?',
  toast: 'Statut mis à jour',
  icon: PlancheIcons.refresh,
  destructive: false,
);
const _cancel = (
  action: TaskAction.cancel,
  question: 'Annuler cette tâche ?',
  toast: 'Statut mis à jour',
  icon: PlancheIcons.closeCircle,
  destructive: true,
);

/// Planche 113 : fiche d'une tâche, checklist et transitions de statut.
class const CleaningTaskScreen({super.key}) extends StatelessWidget {
  Future<void> _run(
    BuildContext context,
    CleaningTaskViewModel viewModel,
    _Step step,
  ) async {
    final confirmed = await confirmPlanning(
      context,
      message: step.question,
      confirmLabel: 'Oui, continuer',
      icon: step.icon,
      destructive: step.destructive,
    );
    if (!confirmed || !context.mounted) return;
    final result = await viewModel.perform(step.action);
    if (!context.mounted) return;
    _report(context, result, step.toast);
  }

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

  void _reportFailure(BuildContext context, WriteResult result) {
    if (context.mounted && result is WriteRefused) {
      showPlancheToast(context, result.message, error: true);
    }
  }

  Widget? _dock(
    BuildContext context,
    CleaningTaskViewModel viewModel,
    CleaningTask task,
  ) {
    PlancheDockButton primary(String label, _Step step) =>
        PlancheDockButton.primary(
          label: label,
          loading: viewModel.busy,
          onPressed: viewModel.busy
              ? null
              : () => _run(context, viewModel, step),
        );
    PlancheDockButton text(String label, _Step step, {bool danger = false}) =>
        PlancheDockButton.text(
          label: label,
          danger: danger,
          onPressed: viewModel.busy
              ? null
              : () => _run(context, viewModel, step),
        );
    return switch (task.status) {
      CleaningStatus.pending => PlancheDock(
        primary: primary('Démarrer la tâche', _start),
        end: [text('Annuler la tâche', _cancel, danger: true)],
      ),
      CleaningStatus.inProgress => PlancheDock(
        primary: primary('Marquer comme terminée', _complete),
        end: [text('Annuler la tâche', _cancel, danger: true)],
      ),
      CleaningStatus.completed => PlancheDock(
        primary: primary('Valider l’inspection', _inspect),
        start: [text('Réouvrir la tâche', _reopen)],
      ),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<CleaningTaskViewModel>();
    final canManage = canManagePlanning(context);
    final task = viewModel.state.dataOrNull;
    final dock = canManage && task != null
        ? _dock(context, viewModel, task)
        : null;
    return PlanchePage(
      header: const PlancheDetailHeader(title: 'Détail tâche'),
      dock: dock,
      body: PlanningBody<CleaningTask>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.detail,
        builder: (context, task) => PlancheScroll(
          hasDock: dock != null,
          onRefresh: viewModel.load,
          children: [
            TaskSummaryCard(task),
            const PlancheSectionHeader(title: 'Informations'),
            TaskInfoCard(task),
            const PlancheSectionHeader(title: 'Affectation'),
            TaskAssigneeCard(task),
            PlancheSectionHeader(
              title: 'Checklist (${task.checklistDone}/${task.checklistTotal})',
            ),
            TaskChecklistCard(
              task,
              onToggle: canManage && task.isChecklistEditable && !viewModel.busy
                  ? (item) async {
                      final result = await viewModel.toggleItem(item);
                      if (!context.mounted) return;
                      _reportFailure(context, result);
                    }
                  : null,
            ),
            if (task.notes case final notes?) ...[
              const PlancheSectionHeader(title: 'Notes'),
              PlancheCard(
                boxed: true,
                child: Text(notes, style: PlancheText.body),
              ),
            ],
            if (task.status == CleaningStatus.inspected ||
                task.status == CleaningStatus.cancelled)
              TaskClosingNote(task.status),
          ],
        ),
      ),
    );
  }
}
