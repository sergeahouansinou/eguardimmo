import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../shared/planche/planche.dart';
import '../models/housekeeping_task.dart';
import 'cleaning_badges.dart';

/// Carte de tâche de « Ménage » (`.ec`) : statut et type, référence à droite,
/// logement et bien, puis date, responsable et priorité.
class const MenageTaskCard(
  final CleaningTask task, {
  super.key,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheRegisterCard(
      onTap: onTap,
      gap: 7,
      semanticLabel: '${task.reference}, ${task.unitLabel}',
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
                  PlancheBadge(label: task.type.label, color: task.type.color),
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              task.unitLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlancheText.t1,
            ),
            Text(
              task.propertyLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlancheText.t2,
            ),
          ],
        ),
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: Wrap(
                spacing: 12,
                runSpacing: 2,
                children: [
                  PlancheMeta(
                    text: Formatters.dateLong(task.scheduledOn),
                    icon: PlancheIcons.calendar,
                  ),
                  PlancheMeta(
                    text: task.assigneeLabel,
                    icon: PlancheIcons.person,
                  ),
                ],
              ),
            ),
            cleaningPriorityBadge(task.priority),
          ],
        ),
      ],
    );
  }
}

/// Carte de tâche d'« Entretiens » (`.cd`) : plus dense, sans bien.
class const EntretienTaskCard(
  final CleaningTask task, {
  super.key,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheRegisterCard(
      onTap: onTap,
      gap: 6,
      semanticLabel: '${task.reference}, ${task.unitLabel}',
      children: [
        Row(
          spacing: 6,
          children: [
            Expanded(
              child: PlancheBadgeRow(
                badges: [
                  cleaningStatusBadge(task.status, entretiens: true),
                  cleaningTypeBadge(task.type, entretiens: true),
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
        Text(
          task.unitLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PlancheText.t1.copyWith(fontSize: 14),
        ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: Wrap(
                spacing: 12,
                runSpacing: 2,
                children: [
                  PlancheMeta(
                    text: Formatters.dateLong(task.scheduledOn),
                    icon: PlancheIcons.calendar,
                  ),
                  PlancheMeta(
                    text: task.assigneeLabel,
                    icon: PlancheIcons.person,
                  ),
                ],
              ),
            ),
            cleaningPriorityBadge(task.priority, entretiens: true),
          ],
        ),
      ],
    );
  }
}
