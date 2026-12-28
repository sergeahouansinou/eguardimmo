import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../shared/planche/planche.dart';
import '../models/incident.dart';
import '../models/incident_enums.dart';
import 'incident_formats.dart';

/// Premier bloc de la fiche : priorité, statut, description, déclarant, dates
/// et lot.
class const IncidentSummary(final IncidentDetail detail, {super.key})
    extends StatelessWidget {
  String? get _place {
    final incident = detail.incident;
    final unit = incident.unit;
    final address = detail.address;
    if (unit == null) return null;
    if (address == null) return unit.label;
    return '${unit.reference} · ${address.line1}, ${address.city}';
  }

  @override
  Widget build(BuildContext context) {
    final incident = detail.incident;
    final place = _place;
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          PlancheBadgeRow(
            badges: [
              incidentPriorityBadge(incident.priority),
              incidentStatusBadge(incident.status),
            ],
          ),
          Text(
            incident.description,
            style: PlancheText.heading.copyWith(fontSize: 15, height: 21 / 15),
          ),
          if (incident.reporterName != null)
            Align(
              alignment: Alignment.centerLeft,
              child: PlancheMeta(
                text: 'Signalé par ${incident.reporterName}',
                icon: PlancheIcons.person,
                maxLines: 2,
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: PlancheMeta(
              text: 'Signalé le ${Formatters.dateLong(incident.reportedOn)}',
              icon: PlancheIcons.clock,
            ),
          ),
          if (incident.status == IncidentStatus.resolved &&
              incident.resolvedOn != null)
            Align(
              alignment: Alignment.centerLeft,
              child: PlancheMeta(
                text: 'Résolu le ${Formatters.dateLong(incident.resolvedOn!)}',
                icon: PlancheIcons.checkCircle,
                color: PlancheColors.accentDark,
                weight: FontWeight.w500,
              ),
            ),
          if (place != null)
            Align(
              alignment: Alignment.centerLeft,
              child: PlancheMeta(
                text: place,
                icon: PlancheIcons.building,
                maxLines: 2,
              ),
            ),
        ],
      ),
    );
  }
}

/// « Élément concerné » : zone, élément, état constaté et note.
class const IncidentElementCard(final Incident incident, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final condition = incident.condition;
    final note = incident.conditionNote;
    return PlancheCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: PlancheMeta(
              text: incident.zone,
              icon: PlancheIcons.location,
              maxLines: 2,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: PlancheMeta(
              text: incident.element,
              icon: PlancheIcons.box,
              maxLines: 2,
            ),
          ),
          if (condition != null)
            Wrap(
              spacing: 4,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('État :', style: PlancheText.t2),
                incidentConditionBadge(condition),
              ],
            ),
          if (note != null && note.isNotEmpty)
            Text(note, style: PlancheText.t2),
        ],
      ),
    );
  }
}

/// Tâches correctives liées : registre cliquable ou message centré.
class const IncidentTasks({
  super.key,
  required final List<IncidentTask> tasks,
  required final ValueChanged<IncidentTask> onOpen,
}) extends StatelessWidget {
  String _subtitle(IncidentTask task) {
    final done = task.doneOn;
    final when = switch (task.status) {
      'open' => 'prévue le ${Formatters.dateLong(task.dueOn)}',
      _ when done != null => Formatters.dateLong(done),
      _ => Formatters.dateLong(task.dueOn),
    };
    return [?task.assigneeName, when].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) {
      return PlancheCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 24),
        child: Column(
          spacing: 8,
          children: [
            Icon(PlancheIcons.seal, size: 32, color: PlancheColors.muted),
            Text('Aucune tâche associée', style: PlancheText.t2),
          ],
        ),
      );
    }
    return PlancheRegister(
      children: [
        for (final task in tasks)
          InkWell(
            onTap: () => onOpen(task),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 3,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        child: Text(
                          task.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: PlancheText.t1,
                        ),
                      ),
                      PlancheBadge(
                        label: taskStatusLabel(task),
                        tone: taskStatusTone(task),
                      ),
                    ],
                  ),
                  Text(
                    _subtitle(task),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: PlancheText.t2,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
