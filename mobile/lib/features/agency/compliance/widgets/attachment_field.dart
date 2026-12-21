import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/services/app_logger.dart';
import '../../../../core/services/file_rejected_exception.dart';
import '../../../../core/services/photo_picker.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/upload_zone.dart';
import '../models/attachment.dart';
import '../services/attachment_picker.dart';
import 'form_fields.dart';

/// Justificatif de la pièce : appareil photo, galerie ou fichier. Le type et
/// la taille sont contrôlés dès le choix, avant tout envoi.
class const AttachmentField({
  super.key,
  required final Attachment? attachment,
  required final ValueChanged<Attachment?> onChanged,
  required final bool optional,
  final String? error,
  final bool enabled = true,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
  static const deniedAccess =
      'L’accès est refusé. Autorisez-le dans les réglages du téléphone.';

  @override
  State<AttachmentField> createState() => _AttachmentFieldState();
}

class _AttachmentFieldState() extends State<AttachmentField> {
  String? _problem;

  Future<void> _pick(Future<Attachment?> Function() choose) async {
    setState(() => _problem = null);
    try {
      final picked = await choose();
      if (picked != null) widget.onChanged(picked);
    } on FileRejectedException catch (rejected) {
      if (mounted) setState(() => _problem = rejected.message);
    } on PlatformException catch (failure, stack) {
      widget.logger.error(
        'Choix du justificatif impossible',
        error: failure,
        stack: stack,
      );
      if (mounted) {
        setState(
          () => _problem = failure.code.contains('denied')
              ? AttachmentField.deniedAccess
              : AsyncViewModel.genericFailure,
        );
      }
    }
  }

  Future<Attachment?> _photo(PhotoSource source) async {
    final photo = await context.read<PhotoPicker>().pick(source);
    return photo == null ? null : Attachment.inspect(photo.bytes, photo.name);
  }

  @override
  Widget build(BuildContext context) {
    final attachment = widget.attachment;
    final message = widget.error ?? _problem;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel('Justificatif', optional: widget.optional),
        if (attachment == null)
          UploadZone(
            title: 'Joindre le justificatif',
            hint: Attachment.accepted,
            icon: Icons.upload_file_outlined,
            error: message,
            disabledReason: widget.enabled ? null : 'Envoi en cours…',
            actions: [
              UploadAction(
                label: 'Photo',
                icon: Icons.photo_camera_outlined,
                onPressed: () => _pick(() => _photo(PhotoSource.camera)),
              ),
              UploadAction(
                label: 'Galerie',
                icon: Icons.photo_library_outlined,
                onPressed: () => _pick(() => _photo(PhotoSource.gallery)),
              ),
              UploadAction(
                label: 'Fichier',
                icon: Icons.folder_open_outlined,
                onPressed: () => _pick(() => attachmentFilePicker.pick()),
              ),
            ],
          )
        else ...[
          RuledGroup(
            children: [
              _Chosen(
                attachment: attachment,
                onRemove: widget.enabled ? () => widget.onChanged(null) : null,
              ),
            ],
          ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: InlineMessage(message: message),
            ),
        ],
      ],
    );
  }
}

class const _Chosen({
  required final Attachment attachment,
  required final VoidCallback? onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            attachment.isImage
                ? Icons.image_outlined
                : Icons.picture_as_pdf_outlined,
            size: AppSpacing.icon,
            color: context.palette.link,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attachment.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
                Text(
                  Formatters.fileSize(attachment.bytes.length),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: context.palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onRemove, child: const Text('Retirer')),
        ],
      ),
    );
  }
}
