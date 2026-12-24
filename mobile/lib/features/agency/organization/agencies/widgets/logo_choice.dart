import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../../core/services/app_logger.dart';
import '../../../../../core/services/photo_picker.dart';
import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/image_header.dart';
import '../../../org_ui/ag_overlays.dart';
import '../../../org_ui/ag_style.dart';

sealed class const LogoChoice();

final class const LogoPicked(final Uint8List bytes, final String mimeType)
    extends LogoChoice;

final class const LogoRefused(final String message) extends LogoChoice;

final class const LogoDismissed() extends LogoChoice;

const _maxBytes = 2 * 1024 * 1024;
const _minSide = 16;
const _maxSide = 2000;
const _camera = IconData(0xf3f6, fontFamily: 'AuthIcons');
const _gallery = IconData(0xf768, fontFamily: 'AuthIcons');

/// Feuille « Ajouter une photo » puis choix de l'image, contrôlée sur ses
/// octets (format, taille, dimensions) selon les règles du serveur.
Future<LogoChoice> chooseLogo(BuildContext context) async {
  final picker = context.read<PhotoPicker>();
  final source = await showAgSheet<PhotoSource>(
    context,
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AgSheetTitle(title: 'Ajouter une photo'),
        AgSheetOption(
          label: 'Appareil photo',
          icon: _camera,
          onTap: () => Navigator.of(sheet).pop(PhotoSource.camera),
        ),
        AgSheetOption(
          label: 'Galerie photo',
          icon: _gallery,
          onTap: () => Navigator.of(sheet).pop(PhotoSource.gallery),
        ),
        AgSheetOption(
          label: 'Fermer',
          icon: AgIcons.close,
          onTap: () => Navigator.of(sheet).pop(),
        ),
        const SizedBox(height: 8),
      ],
    ),
  );
  if (source == null) return const LogoDismissed();
  final PickedPhoto? photo;
  try {
    photo = await picker.pick(source, maxDimension: _maxSide.toDouble());
  } on PlatformException catch (failure, stack) {
    const AppLogger().error(
      'Sélection de photo impossible',
      error: failure,
      stack: stack,
    );
    return LogoRefused(
      failure.code.contains('access_denied')
          ? 'L’accès aux photos est refusé. Autorisez-le dans les réglages de l’appareil.'
          : source == PhotoSource.camera
          ? 'L’appareil photo n’est pas disponible.'
          : AsyncViewModel.genericFailure,
    );
  }
  if (photo == null) return const LogoDismissed();
  final header = ImageHeaders.parse(photo.bytes);
  if (header == null) {
    return const LogoRefused(
      'Format non pris en charge. Choisissez une image JPEG, PNG ou WebP.',
    );
  }
  if (photo.bytes.length > _maxBytes) {
    return const LogoRefused('Le logo ne doit pas dépasser 2 Mo.');
  }
  if (header.width < _minSide ||
      header.height < _minSide ||
      header.width > _maxSide ||
      header.height > _maxSide) {
    return const LogoRefused(
      'Le logo doit mesurer entre 16 et 2000 pixels de côté.',
    );
  }
  return LogoPicked(photo.bytes, header.format.mimeType);
}
