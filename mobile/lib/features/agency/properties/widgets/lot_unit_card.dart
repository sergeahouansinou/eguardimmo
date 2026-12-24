import 'package:flutter/material.dart';

import '../../../../core/media/media_paths.dart';
import '../../../../core/utils/formatters.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';
import '../models/lot_unit_status.dart';
import '../models/unit_characteristics.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import 'lot_controls.dart';
import 'lot_icons.dart';
import 'unit_labels.dart';

/// Article d'un lot dans la liste d'un bien : vignette, état, annexes,
/// compteurs et lien vers les photos.
class const LotUnitCard({
  super.key,
  required final UnitRow row,
  required final List<UnitRow> all,
  required final String organization,
  required final VoidCallback onOpen,
  required final VoidCallback onMenu,
  required final VoidCallback onPhotos,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = row.unit;
    final status = LotUnitStatus.of(row);
    final cover = unit.coverPhotoId;
    final annexes = [
      for (final other in all)
        if (other.unit.parentUnitId == unit.id && !other.unit.isArchived)
          '${other.unit.reference} ${other.unit.type.label}',
    ];
    final tenants = row.occupancy?.lease?.tenantNames ?? '';
    final residential = unit.type.sense == UnitSense.residential;
    int count(String key) => switch (unit.characteristics[key]) {
      final int value => value,
      _ => 0,
    };
    final subtitle = [
      unit.type.label,
      if (unit.surfaceHundredths case final surface?)
        Formatters.surface(surface),
      if (unit.floor case final floor?) floorLabel(floor),
    ].join(' · ');
    return Opacity(
      opacity: unit.isArchived ? .6 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 8, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: SizedBox.square(
                    dimension: 56,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LotPhotoImage(
                        path: cover == null
                            ? null
                            : MediaPaths.unitPhoto(
                                organization,
                                unit.id,
                                cover,
                              ),
                        label: 'Photo du lot ${unit.reference}',
                        icon: 26,
                        cacheWidth: 168,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: onOpen,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Semantics(
                        button: true,
                        label: 'Modifier ${unit.reference}',
                        excludeSemantics: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(unit.reference, style: AgText.row),
                                if (status != null)
                                  Text(
                                    status.label,
                                    style: AgText.of(
                                      12,
                                      16,
                                      weight: FontWeight.w600,
                                      color: status.tone.color,
                                    ),
                                  ),
                              ],
                            ),
                            Text(subtitle, style: AgText.small),
                            if (tenants.isNotEmpty && !unit.isArchived)
                              Text(tenants, style: AgText.small),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Actions pour ${unit.reference}',
                  excludeSemantics: true,
                  child: InkResponse(
                    radius: 24,
                    onTap: onMenu,
                    child: const SizedBox.square(
                      dimension: 40,
                      child: Icon(
                        AgIcons.more,
                        size: 20,
                        color: AgColors.text2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (annexes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                spacing: 6,
                children: [
                  const Icon(
                    LotIcons.link,
                    size: 14,
                    color: AgColors.accentDark,
                  ),
                  Expanded(
                    child: Text(
                      'Annexes : ${annexes.join(' · ')}',
                      style: AgText.of(
                        12,
                        16,
                        weight: FontWeight.w600,
                        color: AgColors.accentDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (residential)
                  Wrap(
                    spacing: 12,
                    children: [
                      _Counter(LotIcons.bed, count('bedrooms')),
                      _Counter(LotIcons.bath, count('bathrooms')),
                      _Counter(LotIcons.rooms, count('rooms')),
                    ],
                  ),
                Semantics(
                  button: true,
                  label: 'Photos (${unit.photoCount})',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onPhotos,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 32),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 4,
                        children: [
                          const Icon(
                            LotIcons.camera,
                            size: 16,
                            color: AgColors.accentDark,
                          ),
                          Flexible(
                            child: Text(
                              'Photos (${unit.photoCount})',
                              style: AgText.of(
                                13,
                                20,
                                weight: FontWeight.w600,
                                color: AgColors.accentDark,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _Counter(final IconData icon, final int value)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      Icon(icon, size: 14, color: AgColors.muted),
      Text('$value', style: AgText.of(12, 20, color: AgColors.text2)),
    ],
  );
}
