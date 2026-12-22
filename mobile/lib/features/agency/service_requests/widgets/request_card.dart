import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/agency_intervention.dart';
import '../../shared/planche/planche.dart';
import '../models/request_enums.dart';
import '../models/service_request.dart';

PlancheBadge requestStatusBadge(InterventionStatus status) =>
    PlancheBadge(label: status.requestLabel, tone: status.requestTone);

PlancheBadge requestPriorityBadge(InterventionPriority priority) =>
    PlancheBadge(label: priority.label, tone: priority.requestTone);

/// Ligne de la liste (`.cd`) : objet et référence, badges, lot et date.
class const RequestCard(
  final ServiceRequest request, {
  super.key,
  final String? nature,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PlancheRegisterCard(
      onTap: onTap,
      semanticLabel: request.title,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                request.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t1,
              ),
            ),
            Flexible(
              child: Text(
                request.reference,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t3,
              ),
            ),
          ],
        ),
        PlancheBadgeRow(
          badges: [
            requestStatusBadge(request.status),
            if (nature != null) PlancheBadge(label: nature!),
            requestPriorityBadge(request.priority),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 2,
          children: [
            if (request.unitReference.isNotEmpty)
              PlancheMeta(
                text: request.unitReference,
                icon: PlancheIcons.building,
              ),
            PlancheMeta(
              text: Formatters.dateLong(request.reportedOn),
              icon: PlancheIcons.clock,
            ),
          ],
        ),
      ],
    );
  }
}
