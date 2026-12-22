import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/planning_enums.dart';
import '../models/planning_task.dart';
import 'planning_formats.dart';

PlancheTone taskTone(TaskStatus status) => switch (status) {
  TaskStatus.open => PlancheTone.warning,
  TaskStatus.done => PlancheTone.ok,
  TaskStatus.cancelled => PlancheTone.neutral,
};

/// Ligne d'une tâche (`.tk`) : case de sélection ou rien, corps cliquable,
/// puis le bouton rapide « terminée » des tâches ouvertes.
class const TaskCard({
  super.key,
  required final PlanningTask task,
  required final DateTime today,
  required final bool selecting,
  required final bool picked,
  required final VoidCallback onOpen,
  required final VoidCallback onPick,
  required final VoidCallback? onQuickDone,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final late = task.daysLate(today);
    final inactive = task.isOpen && task.hasInactiveAssignee;
    final body = Semantics(
      button: true,
      container: true,
      child: InkWell(
        onTap: selecting ? onPick : onOpen,
        child: Padding(
          padding: EdgeInsets.fromLTRB(selecting ? 0 : 14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 2,
            children: [
              Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t1,
              ),
              PlancheMeta(
                icon: PlancheIcons.home,
                text: task.propertyName == null
                    ? 'Aucun bien rattaché'
                    : task.placeLabel,
              ),
              Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: PlancheMeta(
                      icon: PlancheIcons.person,
                      text: task.assigneeLabel,
                    ),
                  ),
                  Flexible(
                    child: PlancheMeta(
                      icon: PlancheIcons.calendar,
                      text: PlanningFormats.day(task.dueOn),
                      color: late > 0
                          ? PlancheColors.error
                          : PlancheColors.muted,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: PlancheBadgeRow(
                  badges: [
                    PlancheBadge(
                      label: task.status.label,
                      tone: taskTone(task.status),
                    ),
                    if (late > 0)
                      PlancheBadge(
                        label: 'En retard de $late j',
                        tone: PlancheTone.danger,
                      ),
                    if (inactive)
                      const PlancheBadge(label: 'Responsable inactif'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        if (selecting)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: PlancheCheck(
              value: picked,
              onChanged: (_) => onPick(),
              semanticLabel: 'Sélectionner ${task.title}',
            ),
          ),
        Expanded(child: body),
        if (!selecting && onQuickDone != null)
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: PlancheHeaderAction(
              icon: PlancheIcons.checkCircle,
              tooltip: 'Marquer ${task.title} comme terminée',
              onPressed: onQuickDone,
            ),
          ),
      ],
    );
  }
}
