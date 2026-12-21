import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/media/media_paths.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import 'cover_thumbnail.dart';
import 'unit_labels.dart';

class const OccupancyBadge(final UnitRow row, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final occupancy = row.occupancy;
    if (row.unit.isArchived) return const StatusPill(label: 'Archivé');
    if (occupancy == null) return const SizedBox.shrink();
    return StatusPill(
      label: occupancy.label,
      tone: occupancy.vacant ? PillTone.warning : PillTone.success,
    );
  }
}

class const UnitTile({
  super.key,
  required final UnitRow row,
  required final String organization,
  required final DisplayMode mode,
  required final VoidCallback onTap,
  final bool showProperty = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = row.unit;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    final title = showProperty ? unit.title : unit.reference;
    final badge = row.unit.isArchived || row.occupancy != null;
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: title,
        subtitle: unitSubtitle(unit),
        trailing: unit.isArchived ? 'Archivé' : row.occupancy?.label,
        onTap: onTap,
      );
    }
    final photo = unit.coverPhotoId;
    final path = photo == null
        ? null
        : MediaPaths.unitPhoto(organization, unit.id, photo);
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xxs,
      children: [
        Text(title, style: theme.textTheme.titleMedium),
        Text(unitSubtitle(unit), style: muted),
        if (row.occupancy?.lease case final lease? when !unit.isArchived)
          Text(
            lease.tenants.isEmpty ? lease.reference : lease.tenantNames,
            style: muted,
          ),
        if (badge) OccupancyBadge(row),
      ],
    );
    return InfoCard(
      onTap: onTap,
      semanticLabel: title,
      child: mode == DisplayMode.cards
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                CoverThumbnail(
                  path: path,
                  label: 'Photo du lot ${unit.reference}',
                  icon: Icons.meeting_room_outlined,
                  width: double.infinity,
                  height: 120,
                ),
                texts,
              ],
            )
          : Row(
              spacing: AppSpacing.md,
              children: [
                CoverThumbnail(
                  path: path,
                  label: 'Photo du lot ${unit.reference}',
                  icon: Icons.meeting_room_outlined,
                ),
                Expanded(child: texts),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppSpacing.icon,
                  color: context.palette.textMuted,
                ),
              ],
            ),
    );
  }
}
