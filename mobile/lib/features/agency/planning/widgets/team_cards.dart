import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/team_service.dart';
import '../models/team_unavailability.dart';
import 'planning_formats.dart';
import 'team_tones.dart';

/// Carte d'un service (`.rc`) : statut et type, référence, nom, horaires et
/// récurrence.
class const ServiceRow({
  super.key,
  required final TeamService service,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return _RegisterRow(
      onTap: onTap,
      label: '${service.name}, ${service.status.label}',
      children: [
        Row(
          spacing: 6,
          children: [
            Expanded(
              child: PlancheBadgeRow(
                badges: [
                  PlancheBadge(
                    label: service.status.label,
                    tone: service.status.tone,
                  ),
                  PlancheBadge(
                    label: service.type.label,
                    tone: service.type.tone,
                  ),
                ],
              ),
            ),
            Text(service.reference, style: PlancheText.t3),
          ],
        ),
        Text(
          service.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PlancheText.t1,
        ),
        Row(
          spacing: 12,
          children: [
            Flexible(
              child: PlancheMeta(icon: PlancheIcons.clock, text: service.hours),
            ),
            Flexible(
              child: PlancheMeta(
                icon: PlancheIcons.sync,
                text: service.recurrenceLabel,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Carte d'une indisponibilité : type et approbation, collaborateur, période
/// et motif.
class const UnavailabilityRow({
  super.key,
  required final TeamUnavailability unavailability,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = unavailability;
    return _RegisterRow(
      onTap: onTap,
      label: '${item.collaborator.label}, ${item.type.label}',
      children: [
        PlancheBadgeRow(
          badges: [
            PlancheBadge(label: item.type.label, tone: item.type.tone),
            PlancheBadge(
              label: approvalLabel(approved: item.isApproved),
              tone: approvalTone(approved: item.isApproved),
            ),
          ],
        ),
        Text(
          item.collaborator.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PlancheText.t1,
        ),
        PlancheMeta(
          icon: PlancheIcons.calendar,
          text: PlanningFormats.period(item.startOn, item.endOn),
        ),
        if (item.reason != null) PlancheMeta(text: item.reason!),
      ],
    );
  }
}

class const _RegisterRow({
  required final List<Widget> children,
  required final VoidCallback onTap,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 2,
                  children: children,
                ),
              ),
              const ExcludeSemantics(
                child: Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Icon(
                    PlancheIcons.chevron,
                    size: 16,
                    color: PlancheColors.chevron,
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
