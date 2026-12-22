import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/media/media_paths.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/rights.dart';
import '../models/unit_photo.dart';
import '../viewmodels/property_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import '../widgets/lot_controls.dart';
import '../widgets/lot_icons.dart';
import '../widgets/lot_photo_tiles.dart';
import '../widgets/lot_photo_viewer.dart';
import '../widgets/lot_toast.dart';

typedef GalleryEntry = ({String unitId, String reference, UnitPhoto photo});

List<GalleryEntry> galleryEntries(List<LotPhotos> lots) => [
  for (final lot in lots)
    for (final photo in lot.photos)
      (unitId: lot.unit.id, reference: lot.unit.reference, photo: photo),
];

class const PropertyGalleryScreen({super.key}) extends StatelessWidget {
  Future<void> _makeMain(BuildContext context, GalleryEntry entry) async {
    final viewModel = context.read<PropertyPhotosViewModel>();
    final outcome = await viewModel.makeMain(entry.unitId, entry.photo);
    if (!context.mounted) return;
    switch (outcome) {
      case WriteSaved():
        showLotToast(context, 'Photo principale mise à jour');
      case WriteRejected(:final message):
        showLotToast(context, message, error: true);
      case WriteSkipped():
        showLotToast(context, 'Une action est déjà en cours.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PropertyPhotosViewModel>();
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final lots = viewModel.state.dataOrNull;
    final count = lots == null ? null : galleryEntries(lots).length;
    String pathOf(GalleryEntry entry) => MediaPaths.unitPhoto(
      viewModel.organization,
      entry.unitId,
      entry.photo.id,
    );
    List<GalleryEntry> current() =>
        galleryEntries(viewModel.state.dataOrNull ?? const []);
    return AgSubPage(
      title: 'Galerie',
      actions: [
        if (count != null)
          LotCountText('$count ${count > 1 ? 'photos' : 'photo'}'),
      ],
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<List<LotPhotos>>(
          state: viewModel.state,
          onRetry: viewModel.load,
          skeleton: SkeletonKind.photo,
          builder: (context, data) {
            final entries = galleryEntries(data);
            if (entries.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  AgEmpty(
                    title: 'Aucune photo pour ce bien',
                    message: 'Les photos se gèrent lot par lot.',
                    icon: LotIcons.gallery,
                  ),
                ],
              );
            }
            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              itemCount: entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final entry = entries[i];
                return LotPhotoCard(
                  path: pathOf(entry),
                  label: entry.photo.caption ?? 'Photo ${i + 1}',
                  index: i + 1,
                  total: entries.length,
                  isMain: entry.photo.isCover,
                  onOpen: () => showLotPhotoViewer(
                    context,
                    index: i,
                    photos: [
                      for (final (n, e) in entries.indexed)
                        (
                          path: pathOf(e),
                          label: e.photo.caption ?? 'Photo ${n + 1}',
                        ),
                    ],
                    action: canWrite
                        ? LotViewerAction(
                            label: (index) => current()[index].photo.isCover
                                ? 'Photo principale'
                                : 'Définir comme photo principale',
                            disabled: (index) => current()[index].photo.isCover,
                            run: (index) =>
                                _makeMain(context, current()[index]),
                          )
                        : null,
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
