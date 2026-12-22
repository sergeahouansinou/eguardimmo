import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/initials.dart';
import '../../shared/planche/planche.dart';
import '../models/planning_enums.dart';
import '../models/planning_task.dart';
import '../services/planning_lookup_service.dart';
import '../viewmodels/task_viewmodel.dart';
import '../widgets/planning_actions.dart';
import '../widgets/planning_body.dart';
import '../widgets/planning_formats.dart';
import '../widgets/planning_link_row.dart';
import '../widgets/planning_links.dart';
import '../widgets/planning_support.dart';
import '../widgets/task_card.dart';

class const TaskScreen({super.key}) extends StatelessWidget {
  Future<void> _edit(BuildContext context, PlanningTask task) async {
    final viewModel = context.read<TaskViewModel>();
    final saved = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyTaskForm,
      arguments: ItemArgs(task),
    );
    if (saved == true) await viewModel.load();
  }

  Future<void> _act(
    BuildContext context,
    Future<WriteResult> Function() action, {
    required String message,
    required String confirmLabel,
    required IconData icon,
    required String done,
    bool destructive = false,
  }) => confirmAndRun(
    context,
    action: action,
    message: message,
    confirmLabel: confirmLabel,
    icon: icon,
    done: done,
    destructive: destructive,
  );

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TaskViewModel>();
    final canManage = canManagePlanning(context);
    final task = viewModel.state.dataOrNull;
    return PlanchePage(
      header: PlancheDetailHeader(
        title: 'Tâche',
        actions: [
          if (task != null && task.isOpen && canManage)
            PlancheHeaderAction(
              icon: PlancheIcons.edit,
              tooltip: 'Modifier la tâche',
              onPressed: () => unawaited(_edit(context, task)),
            ),
        ],
      ),
      body: PlanningBody<PlanningTask>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, task) => _TaskContent(
          task: task,
          dock: canManage,
          links: PlanningLinks(
            lookup: context.read<PlanningLookupService>(),
            organization: viewModel.organization,
          ),
          onRefresh: viewModel.load,
        ),
      ),
      dock: task == null || !canManage ? null : _dock(context, viewModel, task),
    );
  }

  Widget? _dock(
    BuildContext context,
    TaskViewModel viewModel,
    PlanningTask task,
  ) {
    if (task.isOpen) {
      return PlancheDock(
        primary: PlancheDockButton.primary(
          label: 'Marquer terminée',
          icon: PlancheIcons.checkCircle,
          loading: viewModel.busy,
          onPressed: () => unawaited(
            _act(
              context,
              viewModel.complete,
              message: 'Marquer cette tâche comme terminée ?',
              confirmLabel: 'Oui, continuer',
              icon: PlancheIcons.checkCircle,
              done: 'Tâche marquée comme terminée',
            ),
          ),
        ),
        end: [
          PlancheDockButton.text(
            label: 'Annuler la tâche',
            icon: PlancheIcons.closeCircle,
            danger: true,
            onPressed: viewModel.busy
                ? null
                : () => unawaited(
                    _act(
                      context,
                      viewModel.cancel,
                      message: 'Annuler cette tâche ?',
                      confirmLabel: 'Oui, continuer',
                      icon: PlancheIcons.closeCircle,
                      done: 'Tâche annulée',
                      destructive: true,
                    ),
                  ),
          ),
        ],
      );
    }
    return PlancheDock(
      end: [
        PlancheDockButton.text(
          label: 'Rouvrir la tâche',
          icon: PlancheIcons.undo,
          onPressed: viewModel.busy
              ? null
              : () => unawaited(
                  _act(
                    context,
                    viewModel.reopen,
                    message: 'Rouvrir cette tâche ?',
                    confirmLabel: 'Oui, continuer',
                    icon: PlancheIcons.undo,
                    done: 'Tâche rouverte',
                  ),
                ),
        ),
      ],
    );
  }
}

class const _TaskContent({
  required final PlanningTask task,
  required final bool dock,
  required final PlanningLinks links,
  required final Future<void> Function() onRefresh,
}) extends StatelessWidget {
  String _role(String? role) => switch (role) {
    'owner' => 'propriétaire',
    'admin' => 'administrateur',
    'manager' => 'responsable',
    'accountant' => 'comptable',
    _ => '',
  };

  @override
  Widget build(BuildContext context) {
    final today = context.read<AppClock>().now();
    final day = DateTime(today.year, today.month, today.day);
    final late = task.daysLate(day);
    final until = task.dueOn.difference(day).inDays;
    final hasLease = task.leaseId != null;
    final role = _role(task.assigneeRole);
    return PlancheScroll(
      hasDock: dock,
      onRefresh: onRefresh,
      children: [
        PlancheCard(
          boxed: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(
                task.title,
                style: PlancheText.titleLg.copyWith(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
              PlancheBadgeRow(
                badges: [
                  PlancheBadge(
                    label: task.status.label,
                    tone: taskTone(task.status),
                  ),
                  if (task.isOpen)
                    PlancheBadge(
                      label: late > 0
                          ? 'En retard de $late j'
                          : until == 0
                          ? 'Aujourd’hui'
                          : until == 1
                          ? 'Demain'
                          : 'Dans $until jours',
                      tone: late > 0 ? PlancheTone.danger : PlancheTone.info,
                    ),
                ],
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSectionHeader(title: 'Informations'),
            PlancheCard(
              boxed: true,
              child: Column(
                children: [
                  PlancheKvr(
                    label: 'Échéance',
                    value: PlanningFormats.day(task.dueOn),
                  ),
                  PlancheKvr(
                    label: 'Rappel',
                    value: switch (task.remindDaysBefore) {
                      null => 'Aucun',
                      0 => 'Le jour même',
                      final days => PlanningFormats.reminder(days),
                    },
                  ),
                  PlancheKvr(
                    label: 'Créée par',
                    value: task.createdByName ?? 'Ancien membre',
                    divider: task.createdAt != null,
                  ),
                  if (task.createdAt != null)
                    PlancheKvr(
                      label: 'Créée le',
                      value: PlanningFormats.day(task.createdAt!.toLocal()),
                      divider: false,
                    ),
                ],
              ),
            ),
          ],
        ),
        if (task.propertyId != null || hasLease)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PlancheSectionHeader(title: 'Rattachement'),
              PlancheRegister(
                children: [
                  if (task.propertyId != null)
                    PlanningLinkRow(
                      icon: PlancheIcons.home,
                      caption: 'Bien',
                      value: task.placeLabel.isEmpty
                          ? 'Bien rattaché'
                          : task.placeLabel,
                      onTap: () => unawaited(
                        links.openProperty(context, task.propertyId!),
                      ),
                    ),
                  if (hasLease)
                    PlanningLinkRow(
                      icon: PlancheIcons.documentFill,
                      caption: 'Bail',
                      value: task.tenantsLabel.isEmpty
                          ? 'Bail rattaché'
                          : task.tenantsLabel,
                      onTap: () =>
                          unawaited(links.openLease(context, task.leaseId!)),
                    ),
                ],
              ),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PlancheSectionHeader(title: 'Assignation'),
            PlancheCard(
              boxed: true,
              child: Row(
                spacing: 10,
                children: [
                  PlancheAvatar(
                    initials: task.assigneeName == null
                        ? '?'
                        : initialsOf(task.assigneeName!),
                    small: true,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(task.assigneeLabel, style: PlancheText.t1),
                        if (role.isNotEmpty)
                          Text('Collaborateur · $role', style: PlancheText.t3),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (task.status == TaskStatus.done)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const PlancheSectionHeader(title: 'Clôture'),
              PlancheCard(
                boxed: true,
                child: Column(
                  children: [
                    if (task.doneAt != null)
                      PlancheKvr(
                        label: 'Terminée le',
                        value: PlanningFormats.day(task.doneAt!.toLocal()),
                      ),
                    PlancheKvr(
                      label: 'Terminée par',
                      value: task.doneByName ?? 'Ancien membre',
                      divider: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        const PlancheNote(
          text: 'Une tâche n’est jamais supprimée : une tâche annulée ne peut être rouverte que par un responsable ou un administrateur.',
        ),
      ],
    );
  }
}
