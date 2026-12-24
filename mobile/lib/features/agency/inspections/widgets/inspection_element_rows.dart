import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../shared/planche/planche.dart';
import '../models/inspection_element.dart';
import '../services/agency_inspections_service.dart';
import 'inspection_badges.dart';
import 'inspection_photo_thumb.dart';

/// Pièce et ses éléments (`.zh` puis `.reg`) : en-tête de pièce avec
/// compteur, puis une ligne par élément saisi.
class const InspectionZoneGroup({
  super.key,
  required final String organization,
  required final String zone,
  required final List<InspectionElement> elements,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 0),
        child: Row(
          spacing: 6,
          children: [
            const ExcludeSemantics(
              child: Icon(
                PlancheIcons.bed,
                size: 16,
                color: PlancheColors.accentDark,
              ),
            ),
            Expanded(
              child: Text(
                zone,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t1.copyWith(fontSize: 13),
              ),
            ),
            Text('${elements.length}', style: PlancheText.t3),
          ],
        ),
      ),
      PlancheRegister(
        children: [
          for (final element in elements)
            InspectionElementRow(organization: organization, element: element),
        ],
      ),
    ],
  );
}

class const InspectionElementRow({
  super.key,
  required final String organization,
  required final InspectionElement element,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: Text(
                element.type,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: PlancheText.t1.copyWith(fontSize: 13),
              ),
            ),
            PlancheBadge(
              label: element.condition.label,
              tone: element.condition.tone,
            ),
          ],
        ),
        if (element.comment case final comment? when comment.isNotEmpty)
          Text(
            comment,
            style: PlancheText.t2.copyWith(fontSize: 12, height: 16 / 12),
          ),
        if (element.meterLabel case final meter?)
          PlancheMeta(
            text: 'Relevé : $meter m³',
            icon: PlancheIcons.gauge,
            color: PlancheColors.text2,
          ),
        if (element.photos.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final photo in element.photos)
                InspectionPhotoThumb(
                  load: () => context
                      .read<AgencyInspectionsService>()
                      .elementPhoto(organization, photo.id),
                ),
            ],
          ),
      ],
    ),
  );
}
