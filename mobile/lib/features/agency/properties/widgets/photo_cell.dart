import 'package:flutter/material.dart';

import '../../../../core/media/auth_image.dart';
import '../../../../core/media/image_viewer.dart';
import '../../../../core/media/media_paths.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/unit_photo.dart';

class const PhotoCell({
  super.key,
  required final String organization,
  required final String unitId,
  required final UnitPhoto photo,
  required final String label,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: AppRadius.field,
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, box) => AuthImage(
                path: MediaPaths.unitPhoto(organization, unitId, photo.id),
                semanticLabel: label,
                borderRadius: AppRadius.field,
                cacheWidth: 360,
                width: box.maxWidth,
                height: box.maxHeight,
              ),
            ),
            if (photo.isCover)
              Positioned(
                left: AppSpacing.xs,
                bottom: AppSpacing.xs,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: .92),
                    borderRadius: AppRadius.badge,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Text(
                      'Couverture',
                      style: theme.textTheme.labelSmall,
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

typedef PhotoSeries = List<({String unitId, String lot, UnitPhoto photo})>;

Future<void> openPhotoViewer(
  BuildContext context, {
  required MediaRepository media,
  required String organization,
  required PhotoSeries series,
  required int index,
}) => showImageViewer(
  context,
  initialIndex: index,
  images: [
    for (final (i, entry) in series.indexed)
      ViewerImage(
        title: entry.photo.caption ?? 'Lot ${entry.lot} · photo ${i + 1}',
        fileName: 'lot-${entry.lot}-${i + 1}',
        load: () => media.image(
          MediaPaths.unitPhoto(organization, entry.unitId, entry.photo.id),
        ),
      ),
  ],
);
