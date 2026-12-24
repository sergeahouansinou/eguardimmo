import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/services/app_logger.dart';
import '../../../core/services/photo_picker.dart';
import '../../../core/state/async_view_model.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/remote_photo_tile.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/tenant_intervention.dart';
import '../viewmodels/requests_viewmodel.dart';
import 'request_form_parts.dart';

/// Photos d'une demande : vignettes protégées (téléchargées avec le jeton) et,
/// tant que la demande est ouverte, tuile « Ajouter ».
class const RequestPhotos({
  super.key,
  required final TenantIntervention request,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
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
    final documents = [
      for (final file in request.files ?? const <RequestFile>[])
        if (!file.kind.isPhoto) file,
    ];
    final open = request.state.isOpen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        SectionHead(
          title: 'Photos',
          trailing: Text(
            '${photos.length} jointe${photos.length > 1 ? 's' : ''}',
            style: SpText.tiny,
          ),
        ),
        if (photos.isEmpty && !open)
          const Text(
            'Aucune photo n’a été jointe à cette demande.',
            style: SpText.support,
          )
        else
          GridView.count(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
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
              if (open)
                Semantics(
                  button: true,
                  label: 'Ajouter une photo',
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: viewModel.busy
                        ? null
                        : () => showPhotoSourceSheet(context, onPick: _add),
                    child: Container(
                      decoration: BoxDecoration(
                        color: HomeColors.white,
                        border: Border.all(color: HomeColors.control),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 4,
                        children: [
                          viewModel.uploading
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(
                                  SpIcons.camera,
                                  size: 22,
                                  color: HomeColors.accentDark,
                                ),
                          Text(
                            viewModel.uploading ? 'Envoi…' : 'Ajouter',
                            style: SpText.tiny,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        if (_error case final message?)
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: HomeColors.error,
              ),
            ),
          ),
        if (documents.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final file in documents)
                SpTag(text: file.kind.label, tint: true),
            ],
          ),
      ],
    );
  }
}
