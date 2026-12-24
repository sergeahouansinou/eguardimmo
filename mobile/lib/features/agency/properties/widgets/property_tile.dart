import 'package:flutter/material.dart';

import '../../../../core/media/media_paths.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_status_text.dart';
import '../display/property_display_specs.dart';
import 'lot_controls.dart';

String lotsLabel(int count) => '$count lot${count > 1 ? 's' : ''}';

class const PropertyTile({
  super.key,
  required final PropertyRow row,
  required final String organization,
  required final VoidCallback onTap,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final property = row.property;
    final cover = row.cover;
    final archived = property.isArchived;
    final address = property.address.oneLine;
    return Opacity(
      opacity: archived ? .65 : 1,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Semantics(
                button: true,
                label: property.name,
                excludeSemantics: true,
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: SizedBox.square(
                            dimension: 72,
                            child: LotPhotoImage(
                              path: cover == null
                                  ? null
                                  : MediaPaths.unitPhoto(
                                      organization,
                                      cover.unitId,
                                      cover.photoId,
                                    ),
                              label: 'Photo de ${property.name}',
                              icon: 32,
                              cacheWidth: 216,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                property.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AgText.of(
                                  14,
                                  19,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              if (address.isNotEmpty)
                                Text(
                                  address,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgText.of(
                                    12,
                                    17,
                                    color: AgColors.text2,
                                  ),
                                ),
                              Text(
                                '${property.type.label} · ${lotsLabel(property.activeUnitsCount)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AgText.small,
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 1),
                                child: AgStatusText(
                                  items: [
                                    archived
                                        ? ('Archivé', AgTone.neutral)
                                        : ('Actif', AgTone.ok),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Tooltip(
              message: 'Actions pour ${property.name}',
              child: Semantics(
                button: true,
                label: 'Actions pour ${property.name}',
                excludeSemantics: true,
                child: InkWell(
                  onTap: onMore,
                  child: const SizedBox(
                    width: 44,
                    child: Center(
                      child: Icon(
                        AgIcons.more,
                        size: 18,
                        color: AgColors.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
