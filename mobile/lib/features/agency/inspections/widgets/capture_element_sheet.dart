import 'package:flutter/material.dart';

import '../../../../core/services/photo_picker.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/image_header.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/form_sheet.dart';
import '../capture/capture_catalog.dart';
import '../capture/capture_models.dart';

typedef CaptureElementEdit = ({CaptureElement element, bool remove});

/// Saisie d'un élément : pièce, élément, état, commentaire, relevé et
/// photos (caméra ou galerie, réduites avant tout usage).
class const CaptureElementSheet({
  super.key,
  required final CaptureElement element,
  required final PhotoPicker photoPicker,
  required final int photoRoom,
  final bool isNew = true,
}) extends StatefulWidget {
  @override
  State<CaptureElementSheet> createState() => _CaptureElementSheetState();
}

class _CaptureElementSheetState() extends State<CaptureElementSheet> {
  late final _area = TextEditingController(text: widget.element.area);
  late final _name = TextEditingController(text: widget.element.name);
  late final _comment = TextEditingController(text: widget.element.comment);
  late final _meter = TextEditingController(text: widget.element.meter);
  late ElementCondition _condition = widget.element.condition;
  late List<CapturedPhoto> _photos = List.of(widget.element.photos);
  String? _error;
  String? _photoError;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    _area.addListener(_refresh);
    _name.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _area.dispose();
    _name.dispose();
    _comment.dispose();
    _meter.dispose();
    super.dispose();
  }

  int get _room =>
      widget.photoRoom +
      widget.element.photos.fold<int>(
        0,
        (sum, photo) => sum + photo.bytes.length,
      ) -
      _photos.fold<int>(0, (sum, photo) => sum + photo.bytes.length);

  Future<void> _addPhoto(PhotoSource source) async {
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final picked = await widget.photoPicker.pick(source);
      if (!mounted || picked == null) return;
      if (ImageHeaders.parse(picked.bytes) == null) {
        setState(() => _photoError = 'Cette image est illisible.');
      } else if (picked.bytes.length > CaptureElement.maxPhotoBytes ||
          picked.bytes.length > _room) {
        setState(
          () => _photoError =
              'Photo trop lourde (${Formatters.fileSize(picked.bytes.length)}) : le rapport doit rester sous 10 Mo.',
        );
      } else {
        setState(
          () => _photos = [
            ..._photos,
            CapturedPhoto(bytes: picked.bytes, name: picked.name),
          ],
        );
      }
    } on Exception {
      if (mounted) {
        setState(
          () => _photoError = 'La photo n’a pas pu être prise. Vérifiez l’autorisation de l’appareil photo.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _submit() {
    final area = _area.text.trim();
    final name = _name.text.trim();
    if (area.isEmpty || name.isEmpty) {
      setState(() => _error = 'Indiquez la pièce et l’élément.');
      return;
    }
    Navigator.of(context).pop((
      element: widget.element.copyWith(
        area: area,
        name: name,
        condition: _condition,
        comment: _comment.text.trim(),
        meter: _meter.text.trim(),
        photos: _photos,
      ),
      remove: false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final suggestions = CaptureCatalog.elementsFor(_area.text.trim());
    return FormSheet(
      title: widget.isNew ? 'Ajouter un élément' : 'Modifier l’élément',
      submitLabel: 'Enregistrer l’élément',
      error: _error,
      onSubmit: _submit,
      children: [
        Text('Pièce', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final area in CaptureCatalog.areas)
              AppChoiceChip(
                label: area,
                selected: _area.text.trim() == area,
                onSelected: () => setState(() => _area.text = area),
              ),
          ],
        ),
        AppTextField(
          label: 'Autre pièce',
          placeholder: 'Ex. : Bureau',
          controller: _area,
          maxLength: 60,
          textInputAction: TextInputAction.next,
        ),
        Text('Élément', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final suggestion in suggestions)
              AppChoiceChip(
                label: suggestion,
                selected: _name.text.trim() == suggestion,
                onSelected: () => setState(() => _name.text = suggestion),
              ),
          ],
        ),
        AppTextField(
          label: 'Libellé de l’élément',
          placeholder: 'Ex. : Mur côté fenêtre',
          controller: _name,
          maxLength: 80,
        ),
        Text('État', style: theme.textTheme.labelLarge),
        ChoiceWrap(
          children: [
            for (final condition in ElementCondition.values)
              AppChoiceChip(
                label: condition.label,
                selected: condition == _condition,
                onSelected: () => setState(() => _condition = condition),
              ),
          ],
        ),
        if (CaptureCatalog.hasMeter(_area.text.trim(), _name.text.trim()))
          AppTextField(
            label: 'Relevé du compteur',
            placeholder: 'Ex. : 12 345 kWh',
            controller: _meter,
            maxLength: 40,
          ),
        AppTextField(
          label: 'Commentaire',
          placeholder: 'Ex. : trace d’humidité en bas à gauche',
          controller: _comment,
          maxLines: 3,
          maxLength: 500,
        ),
        _Photos(
          photos: _photos,
          picking: _picking,
          error: _photoError,
          canAdd: _photos.length < CaptureElement.maxPhotos,
          onAdd: _addPhoto,
          onRemove: (photo) => setState(() => _photos.remove(photo)),
        ),
        if (!widget.isNew)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.palette.onDangerSoft,
              ),
              onPressed: () =>
                  Navigator.of(context)
                      .pop((element: widget.element, remove: true)),
              child: const Text('Retirer cet élément'),
            ),
          ),
      ],
    );
  }
}

class const _Photos({
  required final List<CapturedPhoto> photos,
  required final bool picking,
  required final String? error,
  required final bool canAdd,
  required final Future<void> Function(PhotoSource source) onAdd,
  required final void Function(CapturedPhoto photo) onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Photos (${photos.length}/${CaptureElement.maxPhotos})',
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (photos.isNotEmpty)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (var i = 0; i < photos.length; i++)
                _Thumb(
                  photo: photos[i],
                  index: i,
                  onRemove: () => onRemove(photos[i]),
                ),
            ],
          ),
        if (canAdd) ...[
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton(
                label: 'Prendre une photo',
                style: AppButtonStyle.outline,
                loading: picking,
                onPressed: picking ? null : () => onAdd(PhotoSource.camera),
              ),
              AppButton(
                label: 'Choisir dans la galerie',
                style: AppButtonStyle.outline,
                onPressed: picking ? null : () => onAdd(PhotoSource.gallery),
              ),
            ],
          ),
        ],
        if (error case final message?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.onDangerSoft,
              ),
            ),
          ),
      ],
    );
  }
}

class const _Thumb({
  required final CapturedPhoto photo,
  required final int index,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Photo ${index + 1}',
    child: SizedBox(
      width: 88,
      height: 88,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.memory(
              photo.bytes,
              fit: BoxFit.cover,
              cacheWidth: 176,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: Colors.black12,
                child: Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              tooltip: 'Retirer la photo ${index + 1}',
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: Colors.black54,
                foregroundColor: Colors.white,
                minimumSize: const Size(28, 28),
              ),
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        ],
      ),
    ),
  );
}
