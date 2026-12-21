import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../../core/services/app_logger.dart';
import '../../../../../core/services/photo_picker.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/upload_zone.dart';
import '../../services/lease_follow_up_service.dart';

class const PickedAttachment({
  required final Uint8List bytes,
  required final String name,
}) {}

class const AttachmentField({
  super.key,
  required final String title,
  required final PickedAttachment? value,
  required final ValueChanged<PickedAttachment?> onChanged,
  final String? errorText,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
  static const hint = 'JPEG, PNG ou WebP · 10 Mo maximum';

  @override
  State<AttachmentField> createState() => _AttachmentFieldState();
}

class _AttachmentFieldState() extends State<AttachmentField> {
  String? _error;

  Future<void> _pick(PhotoSource source) async {
    final picker = context.read<PhotoPicker>();
    setState(() => _error = null);
    final PickedPhoto? photo;
    try {
      photo = await picker.pick(source);
    } on PlatformException catch (failure, stack) {
      widget.logger.error(
        'Sélection de fichier impossible',
        error: failure,
        stack: stack,
      );
      if (mounted) {
        setState(
          () => _error = failure.code.contains('access_denied')
              ? 'L’accès aux photos est refusé. Autorisez-le dans les réglages du téléphone.'
              : source == PhotoSource.camera
              ? 'L’appareil photo n’est pas disponible.'
              : AsyncViewModel.genericFailure,
        );
      }
      return;
    }
    if (photo == null || !mounted) return;
    if (photo.bytes.length > LeaseFollowUpService.maxUploadBytes) {
      setState(() => _error = 'Ce fichier dépasse 10 Mo.');
      return;
    }
    widget.onChanged(PickedAttachment(bytes: photo.bytes, name: photo.name));
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RuledGroup(
            children: [
              RegisterRow(
                title: value.name,
                subtitle: Formatters.fileSize(value.bytes.length),
                icon: Icons.attach_file_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton(
                onPressed: () => widget.onChanged(null),
                child: const Text('Retirer le fichier'),
              ),
            ],
          ),
        ],
      );
    }
    return UploadZone(
      title: widget.title,
      hint: AttachmentField.hint,
      error: _error ?? widget.errorText,
      actions: [
        UploadAction(
          label: 'Prendre une photo',
          icon: Icons.photo_camera_outlined,
          onPressed: () => _pick(PhotoSource.camera),
        ),
        UploadAction(
          label: 'Galerie',
          icon: Icons.photo_library_outlined,
          onPressed: () => _pick(PhotoSource.gallery),
        ),
      ],
    );
  }
}
