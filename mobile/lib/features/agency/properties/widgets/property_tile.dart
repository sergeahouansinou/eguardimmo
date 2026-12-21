import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/media/media_paths.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../display/property_display_specs.dart';
import 'cover_thumbnail.dart';

String lotsLabel(int count) => '$count lot${count > 1 ? 's' : ''}';

class const PropertyTile({
  super.key,
  required final PropertyRow row,
  required final String organization,
  required final DisplayMode mode,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final property = row.property;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: property.name,
        subtitle: '${property.type.label} · ${property.address.city}',
        trailing: property.isArchived
            ? 'Archivé'
            : lotsLabel(property.activeUnitsCount),
        onTap: onTap,
      );
    }
    final cover = row.cover;
    final path = cover == null
        ? null
        : MediaPaths.unitPhoto(organization, cover.unitId, cover.photoId);
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xxs,
      children: [
        Text(property.name, style: theme.textTheme.titleMedium),
        Text(
          '${property.type.label} · ${lotsLabel(property.activeUnitsCount)} actif${property.activeUnitsCount > 1 ? 's' : ''}',
          style: muted,
        ),
        Text(property.address.oneLine, style: muted),
        if (property.isArchived) const StatusPill(label: 'Archivé'),
      ],
    );
    return InfoCard(
      onTap: onTap,
      semanticLabel: property.name,
      child: mode == DisplayMode.cards
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                CoverThumbnail(
                  path: path,
                  label: 'Photo de ${property.name}',
                  width: double.infinity,
                  height: 120,
                ),
                texts,
              ],
            )
          : Row(
              spacing: AppSpacing.md,
              children: [
                CoverThumbnail(path: path, label: 'Photo de ${property.name}'),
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
