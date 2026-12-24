import 'package:flutter/material.dart';

import '../../../../core/media/media_paths.dart';
import '../../properties/viewmodels/unit_list_viewmodel.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../models/unit_row_display.dart';
import 'ag_extra_icons.dart';
import 'ag_status_text.dart';
import 'unit_art.dart';

class const UnitRowTile({
  super.key,
  required final UnitRow row,
  required final List<UnitRow> all,
  required final String organization,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  static IconData _icon(UnitMetaIcon icon) => switch (icon) {
    UnitMetaIcon.bedroom => AgIcons.bed,
    UnitMetaIcon.bathroom => AgExtraIcons.bath,
    UnitMetaIcon.covered => AgExtraIcons.covered,
    UnitMetaIcon.storefront => AgExtraIcons.storefront,
    UnitMetaIcon.lockable => AgExtraIcons.lock,
    UnitMetaIcon.surface => AgIcons.bed,
  };

  @override
  Widget build(BuildContext context) {
    final unit = row.unit;
    final archived = unit.isArchived;
    final photo = unit.coverPhotoId;
    final parent = UnitRowDisplay.parentReference(row, all);
    final label = '${unit.type.label} ${unit.reference}';
    return Semantics(
      button: true,
      label: 'Actions pour $label',
      excludeSemantics: true,
      child: Opacity(
        opacity: archived ? .65 : 1,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                UnitThumb(
                  kind: UnitRowDisplay.artKind(row),
                  photoPath: photo == null
                      ? null
                      : MediaPaths.unitPhoto(organization, unit.id, photo),
                  label: 'Photo du lot ${unit.reference}',
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: Text(
                              unit.type.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AgText.row,
                            ),
                          ),
                          Text(
                            unit.reference,
                            style: AgText.of(
                              12,
                              16,
                              weight: FontWeight.w600,
                              color: AgColors.successDark,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        UnitRowDisplay.subtitle(row),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgText.small,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 2,
                          children: [
                            for (final meta in UnitRowDisplay.meta(row))
                              _Meta(meta: meta, icon: _icon(meta.icon)),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: AgStatusText(
                          items: [
                            if (archived)
                              ('Archivée', AgTone.neutral)
                            else if (row.occupancy case final occupancy?)
                              occupancy.vacant
                                  ? ('Vacant', AgTone.warning)
                                  : ('Loué', AgTone.ok),
                            if (unit.isAnnex)
                              (
                                parent == null ? 'Annexe' : 'Annexe de $parent',
                                AgTone.info,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(AgIcons.more, size: 18, color: AgColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _Meta({required final UnitMeta meta, required final IconData icon})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 4,
    children: [
      if (meta.icon == UnitMetaIcon.surface)
        const SurfaceGlyph()
      else
        Icon(icon, size: 14, color: AgColors.muted),
      Flexible(
        child: Text(
          meta.text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AgText.of(12, 16, color: AgColors.text2),
        ),
      ),
    ],
  );
}
