import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/media/media_repository.dart';
import '../../../../core/services/app_logger.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/upload_zone.dart';
import '../models/unit_photo.dart';
import '../viewmodels/unit_photos_viewmodel.dart';
import 'photo_cell.dart';
import 'photo_sheet.dart';

class const UnitPhotosTab({
  super.key,
  required final String reference,
  required final bool canWrite,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
  static const hint = 'JPEG, PNG ou WebP · 8 Mo maximum · 12 photos par lot';
  static const deniedAccess =
      'L’accès aux photos est refusé. Autorisez-le dans les réglages du téléphone.';

  @override
  State<UnitPhotosTab> createState() => _UnitPhotosTabState();
}

class _UnitPhotosTabState() extends State<UnitPhotosTab> {
  String? _error;

  Future<void> _add(PhotoSource source) async {
    final viewModel = context.read<UnitPhotosViewModel>();
    final picker = context.read<PhotoPicker>();
    setState(() => _error = null);
    final PickedPhoto? photo;
    try {
      photo = await picker.pick(source);
    } on PlatformException catch (failure, stack) {
      widget.logger.error(
        'Sélection de photo impossible',
        error: failure,
        stack: stack,
      );
      if (mounted) {
        setState(
          () => _error = failure.code.contains('access_denied')
              ? UnitPhotosTab.deniedAccess
              : source == PhotoSource.camera
              ? 'L’appareil photo n’est pas disponible.'
              : AsyncViewModel.genericFailure,
        );
      }
      return;
    }
    if (photo == null) return;
    await viewModel.add(photo.bytes, photo.name);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<UnitPhotosViewModel>();
    final media = context.read<MediaRepository>();
    return RefreshIndicator(
      onRefresh: viewModel.load,
      child: AsyncBody<List<UnitPhoto>>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, photos) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          children: [
            if (widget.canWrite) ...[
              UploadZone(
                title: 'Ajouter une photo',
                hint: UnitPhotosTab.hint,
                busy: viewModel.uploading != null,
                busyLabel:
                    'Envoi de ${viewModel.uploading?.name ?? 'la photo'}…',
                error: _error,
                disabledReason: photos.length >= UnitPhoto.maxPerUnit
                    ? 'Ce lot a déjà ${UnitPhoto.maxPerUnit} photos : supprimez-en une avant d’en ajouter.'
                    : null,
                actions: [
                  UploadAction(
                    label: 'Prendre une photo',
                    icon: Icons.photo_camera_outlined,
                    onPressed: () => _add(PhotoSource.camera),
                  ),
                  UploadAction(
                    label: 'Galerie',
                    icon: Icons.photo_library_outlined,
                    onPressed: () => _add(PhotoSource.gallery),
                  ),
                ],
              ),
              for (final attempt in viewModel.failedUploads)
                _FailedUpload(attempt: attempt, viewModel: viewModel),
              const SizedBox(height: AppSpacing.lg),
            ],
            Text(
              '${photos.length} sur ${UnitPhoto.maxPerUnit} photos',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (photos.isEmpty)
              Text(
                'Aucune photo pour ce lot.',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: context.palette.textMuted),
              )
            else
              GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final (index, photo) in photos.indexed)
                    PhotoCell(
                      organization: viewModel.organization,
                      unitId: viewModel.unitId,
                      photo: photo,
                      label:
                          photo.caption ??
                          'Photo ${index + 1} du lot ${widget.reference}',
                      onTap: () => showPhotoSheet(
                        context,
                        photos: viewModel,
                        media: media,
                        reference: widget.reference,
                        photoId: photo.id,
                        canWrite: widget.canWrite,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class const _FailedUpload({
  required final UploadAttempt attempt,
  required final UnitPhotosViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(attempt.name, style: theme.textTheme.labelLarge),
          Text(
            attempt.error ?? 'Envoi impossible.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.onDangerSoft),
          ),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton(
                onPressed: () => viewModel.retry(attempt),
                child: const Text('Réessayer'),
              ),
              TextButton(
                onPressed: () => viewModel.dismiss(attempt),
                child: const Text('Ignorer'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
