import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_logger.dart';
import '../../../core/services/photo_picker.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/remote_photo_tile.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/upload_zone.dart';
import '../models/tenant_intervention.dart';
import '../viewmodels/requests_viewmodel.dart';

/// Photos d'une demande : dépôt tant qu'elle est ouverte, puis la grille des
/// photos du locataire et de l'équipe.
class const RequestPhotos({
  super.key,
  required final TenantIntervention request,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
  static const hint = 'JPEG, PNG ou WebP · 10 Mo maximum par photo';
  static const deniedAccess =
      'L’accès aux photos est refusé. Autorisez-le dans les réglages du téléphone.';

  @override
  State<RequestPhotos> createState() => _RequestPhotosState();
}

class _RequestPhotosState() extends State<RequestPhotos> {
  String? _error;

  Future<void> _add(PhotoSource source) async {
    final viewModel = context.read<RequestDetailViewModel>();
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
              ? RequestPhotos.deniedAccess
              : source == PhotoSource.camera
              ? 'L’appareil photo n’est pas disponible.'
              : AsyncViewModel.genericFailure,
        );
      }
      return;
    }
    if (photo == null) return;
    final error = await viewModel.uploadPhoto(photo.bytes);
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestDetailViewModel>();
    final request = widget.request;
    final photos = request.photos;
    final mine = photos.where((photo) => photo.byTenant).toList();
    final team = photos.where((photo) => !photo.byTenant).toList();
    final documents = [
      for (final file in request.files ?? const <RequestFile>[])
        if (!file.kind.isPhoto) file,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (request.state.isOpen)
          UploadZone(
            title: 'Montrez le problème en photo',
            hint: RequestPhotos.hint,
            busy: viewModel.uploading,
            busyLabel: 'Envoi de la photo…',
            error: _error,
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
        if (photos.isEmpty && !request.state.isOpen)
          const _Empty(message: 'Aucune photo n’a été jointe à cette demande.'),
        if (mine.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          SectionLabel(title: 'Vos photos (${mine.length})'),
          _Grid(photos: mine, viewModel: viewModel),
        ],
        if (team.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          SectionLabel(title: 'Photos de l’équipe (${team.length})'),
          _Grid(photos: team, viewModel: viewModel),
        ],
        if (documents.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.section),
          SectionLabel(title: 'Documents (${documents.length})'),
          Text(
            documents.map((file) => file.kind.label).join(' · '),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Consultez ces documents depuis votre espace web.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.palette.textMuted),
          ),
        ],
      ],
    );
  }
}

class const _Grid({
  required final List<RequestFile> photos,
  required final RequestDetailViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      mainAxisSpacing: AppSpacing.sm,
      crossAxisSpacing: AppSpacing.sm,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final (index, photo) in photos.indexed)
          RemotePhotoTile(
            key: ValueKey(photo.id),
            load: () => viewModel.file(photo.id),
            label: '${photo.kind.label} ${index + 1}',
            caption: switch (photo.createdAt) {
              final at? =>
                'Ajoutée ${photo.byTenant ? 'par vous' : 'par l’équipe'} le ${Formatters.dateTime(at.toLocal())}',
              null => null,
            },
          ),
      ],
    );
  }
}

class const _Empty({required final String message}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.palette.textMuted),
    );
  }
}
