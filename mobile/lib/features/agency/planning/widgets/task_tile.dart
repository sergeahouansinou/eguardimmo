import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/planning_enums.dart';
import '../models/planning_task.dart';

/// Ligne de tâche : case de clôture rapide (ou case de sélection en mode
/// sélection), titre, bien, responsable, échéance et état.
class const TaskTile({
  super.key,
  required final PlanningTask task,
  required final DateTime today,
  required final bool selecting,
  required final bool selected,
  required final bool compact,
  required final VoidCallback onTap,
  required final VoidCallback onLongPress,
  required final VoidCallback? onComplete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final late = task.daysLate(today);
    final details = [
      if (task.placeLabel.isNotEmpty) task.placeLabel,
      if (task.assigneeName case final name?)
        task.hasInactiveAssignee ? '$name (inactif)' : name,
      'Échéance ${Formatters.dateLong(task.dueOn)}',
    ];
    return GestureDetector(
      onLongPress: onLongPress,
      child: InfoCard(
        onTap: onTap,
        semanticLabel: selecting
            ? '${selected ? 'Sélectionnée' : 'Non sélectionnée'} : ${task.title}'
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Leading(
              task: task,
              selecting: selecting,
              selected: selected,
              onComplete: onComplete,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xxs,
                children: [
                  Text(
                    task.title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      decoration: task.status == TaskStatus.done
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  if (!compact)
                    Text(
                      details.join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.textMuted,
                      ),
                    ),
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
                      if (task.priority == TaskPriority.urgent && task.isOpen)
                        const StatusPill(
                          label: 'Urgente',
                          tone: PillTone.warning,
                        ),
                      if (late > 0)
                        StatusPill(
                          label: 'En retard de $late j',
                          tone: PillTone.danger,
                        ),
                      if (task.hasInactiveAssignee)
                        const StatusPill(
                          label: 'Responsable inactif',
                          tone: PillTone.danger,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Leading({
  required final PlanningTask task,
  required final bool selecting,
  required final bool selected,
  required final VoidCallback? onComplete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (selecting) {
      return ExcludeSemantics(
        child: Icon(
          selected ? Icons.check_box_rounded : Icons.check_box_outline_blank,
          color: selected ? p.link : p.textMuted,
        ),
      );
    }
    if (task.isOpen && onComplete != null) {
      return IconButton(
        onPressed: onComplete,
        tooltip: 'Marquer « ${task.title} » comme terminée',
        icon: const Icon(Icons.radio_button_unchecked_rounded),
        iconSize: AppSpacing.icon,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(
          width: AppSpacing.control,
          height: AppSpacing.control,
        ),
        padding: EdgeInsets.zero,
      );
    }
    return SizedBox(
      width: AppSpacing.control,
      height: AppSpacing.control,
      child: ExcludeSemantics(
        child: Icon(
          task.status == TaskStatus.done
              ? Icons.check_circle_rounded
              : Icons.cancel_outlined,
          color: p.textMuted,
          size: AppSpacing.icon,
        ),
      ),
    );
  }
}
