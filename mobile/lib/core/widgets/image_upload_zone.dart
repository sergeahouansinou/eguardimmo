import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../services/app_logger.dart';
import '../services/photo_picker.dart';
import '../state/async_view_model.dart';
import '../utils/image_header.dart';
import 'upload_zone.dart';

/// Choix d'une image (appareil photo ou galerie), contrôle du format réel
/// sur les octets, puis envoi par [upload] qui renvoie un message d'échec ou
/// null. La zone affiche l'attente et l'échec.
class const ImageUploadZone({
  super.key,
  required final String title,
  required final String hint,
  required final Future<String?> Function(Uint8List bytes, String mimeType)
  upload,
  final double maxDimension = PhotoPicker.maxDimension,
  final AppLogger logger = const AppLogger(),
}) extends StatefulWidget {
  static const deniedAccess =
      'L’accès aux photos est refusé. Autorisez-le dans les réglages de l’appareil.';
  static const unsupportedFormat =
      'Format non pris en charge. Choisissez une image JPEG, PNG ou WebP.';

  @override
  State<ImageUploadZone> createState() => _ImageUploadZoneState();
}

class _ImageUploadZoneState() extends State<ImageUploadZone> {
  bool _busy = false;
  String? _error;

  Future<void> _add(PhotoSource source) async {
    final picker = context.read<PhotoPicker>();
    setState(() => _error = null);
    final PickedPhoto? photo;
    try {
      photo = await picker.pick(source, maxDimension: widget.maxDimension);
    } on PlatformException catch (failure, stack) {
      widget.logger.error(
        'Sélection de photo impossible',
        error: failure,
        stack: stack,
      );
      if (mounted) {
        setState(
          () => _error = failure.code.contains('access_denied')
              ? ImageUploadZone.deniedAccess
              : source == PhotoSource.camera
              ? 'L’appareil photo n’est pas disponible.'
              : AsyncViewModel.genericFailure,
        );
      }
      return;
    }
    if (photo == null) return;
    final header = ImageHeaders.parse(photo.bytes);
    if (header == null) {
      setState(() => _error = ImageUploadZone.unsupportedFormat);
      return;
    }
    setState(() => _busy = true);
    final failure = await widget.upload(photo.bytes, header.format.mimeType);
    if (mounted) {
      setState(() {
        _busy = false;
        _error = failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return UploadZone(
      title: widget.title,
      hint: widget.hint,
      busy: _busy,
      busyLabel: 'Envoi de l’image…',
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
    );
  }
}
