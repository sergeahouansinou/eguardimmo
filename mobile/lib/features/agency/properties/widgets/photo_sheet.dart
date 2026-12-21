import 'package:flutter/material.dart';

import '../../../../core/media/auth_image.dart';
import '../../../../core/media/media_paths.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../models/unit_photo.dart';
import '../viewmodels/unit_photos_viewmodel.dart';
import '../viewmodels/write_guard.dart';
import 'photo_cell.dart';

Future<void> showPhotoSheet(
  BuildContext context, {
  required UnitPhotosViewModel photos,
  required MediaRepository media,
  required String reference,
  required String photoId,
  required bool canWrite,
}) => showAppSheet<void>(
  context,
  builder: (sheet) => _PhotoSheet(
    photos: photos,
    media: media,
    reference: reference,
    photoId: photoId,
    canWrite: canWrite,
  ),
);

class const _PhotoSheet({
  required final UnitPhotosViewModel photos,
  required final MediaRepository media,
  required final String reference,
  required final String photoId,
  required final bool canWrite,
}) extends StatefulWidget {
  @override
  State<_PhotoSheet> createState() => _PhotoSheetState();
}

class _PhotoSheetState() extends State<_PhotoSheet> {
  late final TextEditingController _caption = TextEditingController(
    text: _photo?.caption,
  );
  String? _error;

  UnitPhoto? get _photo {
    for (final photo in widget.photos.state.dataOrNull ?? const <UnitPhoto>[]) {
      if (photo.id == widget.photoId) return photo;
    }
    return null;
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _run(Future<WriteOutcome> Function() action) async {
    final outcome = await action();
    if (!mounted) return;
    setState(() => _error = outcome is WriteRejected ? outcome.message : null);
  }

  Future<void> _remove(UnitPhoto photo) async {
    final confirmed = await confirmAction(
      context,
      title: 'Supprimer cette photo ?',
      message: 'La photo sera retirée du lot. Cette action ne peut pas être annulée.',
      confirmLabel: 'Supprimer',
    );
    if (!confirmed || !mounted) return;
    final outcome = await widget.photos.remove(photo);
    if (!mounted) return;
    if (outcome is WriteSaved) {
      Navigator.of(context).pop();
    } else if (outcome is WriteRejected) {
      setState(() => _error = outcome.message);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.photos,
    builder: (context, _) {
      final photo = _photo;
      if (photo == null) return const SizedBox.shrink();
      final list = widget.photos.state.dataOrNull ?? const <UnitPhoto>[];
      final index = list.indexWhere((p) => p.id == photo.id);
      final busy = widget.photos.busy;
      final theme = Theme.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Photo ${index + 1} sur ${list.length}',
              style: theme.textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          InkWell(
            borderRadius: AppRadius.field,
            onTap: () => openPhotoViewer(
              context,
              media: widget.media,
              organization: widget.photos.organization,
              series: [
                for (final p in list)
                  (
                    unitId: widget.photos.unitId,
                    lot: widget.reference,
                    photo: p,
                  ),
              ],
              index: index,
            ),
            child: SizedBox(
              height: 200,
              child: AuthImage(
                path: MediaPaths.unitPhoto(
                  widget.photos.organization,
                  widget.photos.unitId,
                  photo.id,
                ),
                semanticLabel:
                    photo.caption ?? 'Photo du lot ${widget.reference}',
                borderRadius: AppRadius.field,
                cacheWidth: 800,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (widget.canWrite) ...[
            AppTextField(
              label: 'Légende',
              placeholder: 'Salon, façade, cuisine…',
              controller: _caption,
              maxLength: 200,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Enregistrer la légende',
              style: AppButtonStyle.outline,
              expanded: true,
              loading: busy,
              onPressed: () => _run(
                () => widget.photos.setCaption(photo, _caption.text.trim()),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ActionRow(
              children: [
                if (!photo.isCover)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _run(() => widget.photos.makeCover(photo)),
                    child: const Text('Définir comme couverture'),
                  ),
                if (index > 0)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _run(() => widget.photos.move(photo, by: -1)),
                    child: const Text('Monter'),
                  ),
                if (index >= 0 && index < list.length - 1)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => _run(() => widget.photos.move(photo, by: 1)),
                    child: const Text('Descendre'),
                  ),
                TextButton(
                  onPressed: busy ? null : () => _remove(photo),
                  child: const Text('Supprimer'),
                ),
              ],
            ),
          ] else if (photo.caption case final caption?)
            Text(caption, style: theme.textTheme.bodyLarge),
          if (photo.isCover)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Text(
                'Photo de couverture',
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (_error case final message?) ...[
            const SizedBox(height: AppSpacing.sm),
            InlineMessage(message: message),
          ],
        ],
      );
    },
  );
}
