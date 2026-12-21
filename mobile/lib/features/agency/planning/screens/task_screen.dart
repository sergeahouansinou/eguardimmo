import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/nav_tile.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../core/widgets/write_reporting.dart';
import '../models/planning_enums.dart';
import '../models/planning_task.dart';
import '../models/task_detail.dart';
import '../services/planning_lookup_service.dart';
import '../viewmodels/task_viewmodel.dart';
import '../widgets/planning_links.dart';
import '../widgets/planning_support.dart';

class const TaskScreen({super.key}) extends StatefulWidget {
  @override
  State<TaskScreen> createState() => _TaskScreenState();
}

class _TaskScreenState()
    extends State<TaskScreen>
    with WriteReporting<TaskScreen> {
  Future<void> _edit(PlanningTask task) async {
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyTaskForm,
      arguments: ItemArgs(task),
    );
    if (saved == true && mounted) await context.read<TaskViewModel>().load();
  }

  Future<void> _confirmed(
    Future<WriteResult> Function() action, {
    required String title,
    required String message,
    required String confirmLabel,
    required String success,
    bool destructive = false,
  }) async {
    final confirmed = await confirmAction(
      context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      keepLabel: 'Revenir',
      destructive: destructive,
    );
    if (confirmed) await report(action, success);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskViewModel>();
    final canManage = canManagePlanning(context);
    final task = viewModel.state.dataOrNull?.task;
    final today = context.read<AppClock>().now();
    return SubPageScaffold(
      title: 'Tâche',
      fallbackRoute: RouteName.agencyTasks,
      action: task != null && task.isOpen && canManage
          ? AppIconButton(
              icon: Icons.edit_outlined,
              tooltip: 'Modifier la tâche',
              onPressed: () => _edit(task),
            )
          : null,
      footer: task == null
          ? null
          : ActionRow(
              alignment: WrapAlignment.center,
              children: [
                if (task.isOpen)
                  AppButton(
                    label: 'Marquer terminée',
                    loading: viewModel.busy,
                    onPressed: () => _confirmed(
                      viewModel.complete,
                      title: 'Marquer cette tâche comme terminée ?',
                      message: '« ${task.title} » sera clôturée à votre nom.',
                      confirmLabel: 'Marquer terminée',
                      success: 'Tâche marquée comme terminée.',
                    ),
                  ),
                if (task.isOpen && canManage)
                  AppButton(
                    label: 'Annuler la tâche',
                    style: AppButtonStyle.dangerOutline,
                    onPressed: viewModel.busy
                        ? null
                        : () => _confirmed(
                            viewModel.cancel,
                            title: 'Annuler cette tâche ?',
                            message: 'Une tâche annulée ne peut être rouverte que par un responsable ou un administrateur.',
                            confirmLabel: 'Annuler la tâche',
                            success: 'Tâche annulée.',
                            destructive: true,
                          ),
                  ),
                if (!task.isOpen &&
                    (task.status == TaskStatus.done || canManage))
                  AppButton(
                    label: 'Rouvrir la tâche',
                    style: AppButtonStyle.outline,
                    loading: viewModel.busy,
                    onPressed: () => _confirmed(
                      viewModel.reopen,
                      title: 'Rouvrir cette tâche ?',
                      message: '« ${task.title} » repasse à l’état ouvert.',
                      confirmLabel: 'Rouvrir',
                      success: 'Tâche rouverte.',
                    ),
                  ),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<TaskDetail>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, data) =>
              _Content(data: data, today: today, error: writeError),
        ),
      ),
    );
  }
}

class const _Content({
  required final TaskDetail data,
  required final DateTime today,
  final String? error,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final task = data.task;
    final links = PlanningLinks(
      lookup: context.read<PlanningLookupService>(),
      organization: context.read<TaskViewModel>().organization,
    );
    final late = task.daysLate(today);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        if (error != null) ...[
          InlineMessage(message: error!),
          const SizedBox(height: AppSpacing.md),
        ],
        Text(task.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            StatusPill(
              label: task.status.label,
              tone: switch (task.status) {
                TaskStatus.open => PillTone.info,
                TaskStatus.done => PillTone.success,
                TaskStatus.cancelled => PillTone.neutral,
              },
            ),
            if (late > 0)
              StatusPill(label: 'En retard de $late j', tone: PillTone.danger),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Informations'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Échéance',
              value: Formatters.dateLong(task.dueOn),
            ),
            KeyValueRow(label: 'Priorité', value: task.priority.label),
            KeyValueRow(
              label: 'Rappel',
              value: task.remindDaysBefore == null
                  ? 'Aucun'
                  : task.remindDaysBefore == 0
                  ? 'Le jour même'
                  : '${task.remindDaysBefore} jour(s) avant',
            ),
          ],
        ),
        if (task.propertyId != null ||
            task.leaseId != null ||
            task.tenants.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Rattachement'),
          RuledGroup(
            children: [
              if (task.propertyId case final id?)
                NavTile(
                  icon: Icons.apartment_rounded,
                  title: 'Bien',
                  subtitle: task.placeLabel.isEmpty
                      ? 'Voir le bien'
                      : task.placeLabel,
                  onTap: () => links.openProperty(context, id),
                ),
              if (task.leaseId case final id?)
                NavTile(
                  icon: Icons.description_outlined,
                  title: 'Bail',
                  subtitle: 'Voir le bail lié',
                  onTap: () => links.openLease(context, id),
                ),
              if (task.tenants.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  child: KeyValueRow(
                    label: 'Locataires',
                    value: task.tenants.map((t) => t.name).join(', '),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Assignation'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Responsable',
              value: task.assigneeUserId == null
                  ? 'Non assignée'
                  : task.hasInactiveAssignee
                  ? '${task.assigneeName ?? 'Ancien membre'} (inactif)'
                  : task.assigneeName ?? 'Membre de l’équipe',
              tone: task.hasInactiveAssignee ? PillTone.danger : null,
            ),
          ],
        ),
        if (task.status == TaskStatus.done) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionLabel(title: 'Clôture'),
          RuledFacts(
            children: [
              if (task.doneAt case final doneAt?)
                KeyValueRow(
                  label: 'Terminée le',
                  value: Formatters.dateTime(doneAt.toLocal()),
                ),
              if (data.doneByName case final name?)
                KeyValueRow(label: 'Terminée par', value: name),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Une tâche n’est jamais supprimée : une tâche annulée ne peut être '
          'rouverte que par un responsable ou un administrateur.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
