import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/initials.dart';
import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';
import '../models/housekeeping_task.dart';

String _stamp(DateTime value) {
  final local = value.toLocal();
  return '${Formatters.dateLong(local)} '
      '${DateFormat.Hm(Formatters.locale).format(local)}';
}

Color _barColor(CleaningStatus status) => switch (status) {
  CleaningStatus.pending => PlancheColors.warnSoft,
  CleaningStatus.cancelled => PlancheColors.error,
  _ => PlancheColors.accent,
};

class const TaskSummaryCard(final CleaningTask task, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: PlancheColors.white,
        borderRadius: BorderRadius.circular(PlancheLayout.radius),
        border: Border.all(color: PlancheColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(PlancheLayout.radius - 1),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: _barColor(task.status),
                child: const SizedBox(width: 4),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: [
                      Row(
                        spacing: 6,
                        children: [
                          Expanded(
                            child: PlancheBadgeRow(
                              badges: [
                                PlancheBadge(
                                  label: task.status.label,
                                  tone: task.status.tone,
                                ),
                                PlancheBadge(
                                  label: task.type.label,
                                  color: task.type.color,
                                ),
                                PlancheBadge(
                                  label: task.priority.label,
                                  color: task.priority.color,
                                ),
                              ],
                            ),
                          ),
                          Flexible(
                            child: Text(
                              task.reference,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: PlancheText.t3,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        spacing: 10,
                        children: [
                          const PlancheThumb(size: 48),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  task.unitLabel,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: PlancheText.t1.copyWith(fontSize: 15),
                                ),
                                Text(
                                  task.propertyLabel,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: PlancheText.t2,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const TaskInfoCard(final CleaningTask task, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = task.status;
    final started = task.startedAt;
    final completed = task.completedAt;
    final rows = <(String, String)>[
      ('Bien', task.propertyLabel),
      ('Unité', task.unitLabel),
      ('Date planifiée', Formatters.dateLong(task.scheduledOn)),
      if (started != null && status != CleaningStatus.cancelled)
        ('Démarrée', _stamp(started)),
      if (completed != null && status.isDone) ('Terminée', _stamp(completed)),
      if (task.durationMinutes != null && status.isDone)
        ('Durée', '${task.durationMinutes} min'),
      if (status == CleaningStatus.inspected && task.inspectedByName != null)
        ('Inspectée par', task.inspectedByName!),
    ];
    return PlancheCard(boxed: true, child: PlancheKvrList(rows: rows));
  }
}

class const TaskAssigneeCard(final CleaningTask task, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final assignee = task.assignee;
    final assignedAt = task.assignedAt;
    return PlancheCard(
      boxed: true,
      child: Row(
        spacing: 10,
        children: [
          PlancheAvatar(
            initials: assignee?.name == null
                ? '–'
                : initialsOf(assignee!.name!),
            small: true,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.assigneeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: PlancheText.t1.copyWith(fontSize: 13),
                ),
                if (assignedAt != null)
                  Text(
                    'Affecté le ${Formatters.dateLong(assignedAt.toLocal())}',
                    style: PlancheText.t3,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const TaskChecklistCard(
  final CleaningTask task, {
  super.key,
  required final ValueChanged<ChecklistItem>? onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = task.items ?? const <ChecklistItem>[];
    return PlancheCard(
      boxed: true,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: PlancheProgress(
              value: task.checklistRatio,
              semanticLabel:
                  '${task.checklistDone} sur ${task.checklistTotal} éléments faits',
            ),
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text('Aucun élément.', style: PlancheText.t2),
            ),
          for (final item in items)
            InkWell(
              onTap: onToggle == null ? null : () => onToggle!(item),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  spacing: 12,
                  children: [
                    PlancheCheck(value: item.done, semanticLabel: item.label),
                    Expanded(
                      child: Text(
                        item.label,
                        style: PlancheText.body.copyWith(
                          color: item.done
                              ? PlancheColors.muted
                              : PlancheColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class const TaskClosingNote(final CleaningStatus status, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final inspected = status == CleaningStatus.inspected;
    final color = inspected ? PlancheColors.okDark : PlancheColors.error;
    return PlancheCard(
      boxed: true,
      child: Row(
        spacing: 8,
        children: [
          Icon(
            inspected ? PlancheIcons.sealFill : PlancheIcons.closeCircle,
            size: 20,
            color: color,
          ),
          Expanded(
            child: Text(
              inspected ? 'Tâche inspectée et validée' : 'Tâche annulée',
              style: PlancheText.t1.copyWith(fontSize: 13, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
