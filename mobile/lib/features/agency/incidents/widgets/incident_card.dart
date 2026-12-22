import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/incident.dart';
import '../models/incident_enums.dart';
import 'incident_formats.dart';

/// Ligne de la liste (`.cd`) : priorité, statut et nombre de tâches, description,
/// élément et lot, ancienneté et mention « Résolu ».
class const IncidentCard(
  final Incident incident, {
  super.key,
  required final DateTime now,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tasks = taskCountLabel(incident.taskCount);
    return PlancheRegisterCard(
      onTap: onTap,
      semanticLabel: incident.description,
      children: [
        PlancheBadgeRow(
          badges: [
            incidentPriorityBadge(incident.priority),
            incidentStatusBadge(incident.status),
          ],
          trailing: Align(
            alignment: Alignment.centerRight,
            child: Text(
              tasks,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PlancheText.t3,
            ),
          ),
        ),
        Text(incident.description, style: PlancheText.body),
        PlancheMeta(text: incident.placeLabel, icon: PlancheIcons.location),
        Wrap(
          spacing: 10,
          runSpacing: 2,
          children: [
            PlancheMeta(
              text: agoLabel(incident.reportedOn, now),
              icon: PlancheIcons.clock,
            ),
            if (incident.status == IncidentStatus.resolved)
              const PlancheMeta(
                text: 'Résolu',
                icon: PlancheIcons.checkCircle,
                color: PlancheColors.accentDark,
                weight: FontWeight.w500,
              ),
          ],
        ),
      ],
    );
  }
}
