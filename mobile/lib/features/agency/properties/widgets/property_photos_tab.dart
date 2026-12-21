import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/media/media_repository.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/ruled.dart';
import '../viewmodels/property_viewmodel.dart';

import 'photo_cell.dart';

class const PropertyPhotosTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final photos = context.watch<PropertyPhotosViewModel>();
    final media = context.read<MediaRepository>();
    return RefreshIndicator(
      onRefresh: photos.load,
      child: AsyncBody<List<LotPhotos>>(
        state: photos.state,
        onRetry: photos.load,
        isEmpty: (lots) => lots.every((lot) => lot.photos.isEmpty),
        emptyMessage: 'Aucune photo dans les lots de ce bien.',
        builder: (context, lots) {
          final series = [
            for (final lot in lots)
              for (final photo in lot.photos)
                (unitId: lot.unit.id, lot: lot.unit.reference, photo: photo),
          ];
          final starts = <int>[];
          var running = 0;
          for (final lot in lots) {
            starts.add(running);
            running += lot.photos.length;
          }
          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              for (final (index, lot) in lots.indexed)
                if (lot.photos.isNotEmpty) ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenGutter,
                      AppSpacing.lg,
                      AppSpacing.screenGutter,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: SectionLabel(
                        title: 'Lot ${lot.unit.reference}',
                        trailing: TextButton(
                          onPressed: () => Navigator.pushNamed<Object?>(
                            context,
                            RouteName.agencyUnit,
                            arguments: ResourceArgs(lot.unit.id, tab: 1),
                          ),
                          child: const Text('Voir le lot'),
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenGutter,
                    ),
                    sliver: _Grid(
                      organization: photos.organization,
                      lot: lot,
                      first: starts[index],
                      series: series,
                      media: media,
                    ),
                  ),
                ],
            ],
          );
        },
      ),
    );
  }
}

class const _Grid({
  required final String organization,
  required final LotPhotos lot,
  required final int first,
  required final PhotoSeries series,
  required final MediaRepository media,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SliverGrid.builder(
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 3,
      mainAxisSpacing: AppSpacing.sm,
      crossAxisSpacing: AppSpacing.sm,
    ),
    itemCount: lot.photos.length,
    itemBuilder: (context, index) {
      final photo = lot.photos[index];
      return PhotoCell(
        organization: organization,
        unitId: lot.unit.id,
        photo: photo,
        label:
            photo.caption ?? 'Photo ${index + 1} du lot ${lot.unit.reference}',
        onTap: () => openPhotoViewer(
          context,
          media: media,
          organization: organization,
          series: series,
          index: first + index,
        ),
      );
    },
  );
}
