import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/media/media_paths.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/rights.dart';
import '../models/unit_photo.dart';
import '../viewmodels/unit_photos_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import '../widgets/lot_controls.dart';
import '../widgets/lot_dialog.dart';
import '../widgets/lot_icons.dart';
import '../widgets/lot_photo_tiles.dart';
import '../widgets/lot_photo_viewer.dart';
import '../widgets/lot_toast.dart';

class const UnitImagesScreen({
  super.key,
  final String? reference,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
  static const deniedAccess =
      'L’accès aux photos est refusé. Autorisez-le dans les réglages du téléphone.';

  @override
  State<UnitImagesScreen> createState() => _UnitImagesScreenState();
}

class _UnitImagesScreenState() extends State<UnitImagesScreen> {
  Future<void> _chooseSource() async {
    final viewModel = context.read<UnitPhotosViewModel>();
    final count = viewModel.state.dataOrNull?.length ?? 0;
    if (count >= UnitPhoto.maxPerUnit) {
      showLotToast(
        context,
        '${UnitPhoto.maxPerUnit} photos maximum par unité',
        error: true,
      );
      return;
    }
    final source = await showAgSheet<PhotoSource>(
      context,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AgSheetHeader(title: 'Ajouter des photos'),
          AgSheetGroup(
            children: [
              AgSheetRow(
                label: 'Prendre une photo',
                icon: LotIcons.camera,
                onTap: () => Navigator.of(sheet).pop(PhotoSource.camera),
              ),
              AgSheetRow(
                label: 'Choisir dans la galerie',
                icon: LotIcons.photos,
                onTap: () => Navigator.of(sheet).pop(PhotoSource.gallery),
              ),
            ],
          ),
        ],
      ),
    );
    if (source != null && mounted) await _add(source);
  }

  Future<void> _add(PhotoSource source) async {
    final viewModel = context.read<UnitPhotosViewModel>();
    final picker = context.read<PhotoPicker>();
    final PickedPhoto? photo;
    try {
      photo = await picker.pick(source);
    } on PlatformException catch (failure, stack) {
      widget.logger.error(
        'Sélection de photo impossible',
        error: failure,
        stack: stack,
      );
      if (!mounted) return;
      showLotToast(
        context,
        failure.code.contains('access_denied')
            ? UnitImagesScreen.deniedAccess
            : source == PhotoSource.camera
            ? 'L’appareil photo n’est pas disponible.'
            : AsyncViewModel.genericFailure,
        error: true,
      );
      return;
    }
    if (photo == null) return;
    final attempt = await viewModel.add(photo.bytes, photo.name);
    if (!mounted) return;
    if (attempt.status == UploadStatus.failed) {
      showLotToast(context, attempt.error ?? 'Envoi impossible.', error: true);
    } else {
      showLotToast(context, '1 photo ajoutée');
    }
  }

  Future<void> _delete(UnitPhoto photo) async {
    final viewModel = context.read<UnitPhotosViewModel>();
    final confirmed = await showLotDialog(
      context,
      title: 'Supprimer',
      icon: LotIcons.alert,
      tone: AgColors.error,
      message: 'Supprimer cette photo ? Cette action est irréversible.',
      cancelLabel: 'Non',
      confirmLabel: 'Oui, supprimer',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final outcome = await viewModel.remove(photo);
    if (!mounted) return;
    switch (outcome) {
      case WriteSaved():
        showLotToast(context, 'Photo supprimée');
      case WriteRejected(:final message):
        showLotToast(context, message, error: true);
      case WriteSkipped():
        showLotToast(context, 'Une action est déjà en cours.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnitPhotosViewModel>();
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final photos = viewModel.state.dataOrNull;
    final reference = widget.reference;
    List<LotViewerPhoto> viewerPhotos(List<UnitPhoto> list) => [
      for (final (i, photo) in list.indexed)
        (
          path: MediaPaths.unitPhoto(
            viewModel.organization,
            viewModel.unitId,
            photo.id,
          ),
          label: photo.caption ?? 'Photo ${i + 1}',
        ),
    ];
    return AgSubPage(
      title: 'Photos',
      actions: [
        if (canWrite)
          AgIconAction(
            icon: LotIcons.camera,
            tooltip: 'Ajouter des photos',
            onPressed: _chooseSource,
          ),
        if (photos != null)
          LotCountText(
            '${photos.length} ${photos.length > 1 ? 'photos' : 'photo'}',
          ),
      ],
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<List<UnitPhoto>>(
          state: viewModel.state,
          onRetry: viewModel.load,
          skeleton: SkeletonKind.photo,
          builder: (context, list) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            children: [
              for (final attempt in viewModel.failedUploads)
                _FailedUpload(attempt: attempt, viewModel: viewModel),
              if (list.isEmpty)
                Column(
                  children: [
                    const AgEmpty(
                      title: 'Aucune photo pour cette unité',
                      icon: LotIcons.gallery,
                    ),
                    if (canWrite) _EmptyAction(onPressed: _chooseSource),
                  ],
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
                  child: Text(
                    reference == null ? 'Photos' : 'Photos · $reference',
                    style: AgText.row,
                  ),
                ),
                GridView.count(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    for (final (i, photo) in list.indexed)
                      LotPhotoSquare(
                        path: MediaPaths.unitPhoto(
                          viewModel.organization,
                          viewModel.unitId,
                          photo.id,
                        ),
                        label: photo.caption ?? 'Photo ${i + 1}',
                        index: i + 1,
                        total: list.length,
                        onOpen: () => showLotPhotoViewer(
                          context,
                          photos: viewerPhotos(list),
                          index: i,
                        ),
                        onDelete: canWrite ? () => _delete(photo) : null,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class const _EmptyAction({required final VoidCallback onPressed})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      button: true,
      label: 'Ajouter des photos',
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          width: 180,
          height: 44,
          child: Center(
            child: Text(
              'Ajouter des photos',
              style: AgText.of(
                15,
                20,
                weight: FontWeight.w600,
                color: AgColors.accentDark,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const _FailedUpload({
  required final UploadAttempt attempt,
  required final UnitPhotosViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
    decoration: BoxDecoration(
      color: AgColors.errorTint,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AgColors.error),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${attempt.name} : ${attempt.error ?? 'envoi impossible'}',
          style: AgText.of(13, 18, color: AgColors.text2),
        ),
        Wrap(
          children: [
            AgTextAction(
              label: 'Réessayer',
              onPressed: () => viewModel.retry(attempt),
            ),
            AgTextAction(
              label: 'Ignorer',
              onPressed: () => viewModel.dismiss(attempt),
            ),
          ],
        ),
      ],
    ),
  );
}
