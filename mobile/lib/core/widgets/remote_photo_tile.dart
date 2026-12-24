import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/api_exception.dart';
import '../services/file_rejected_exception.dart';
import '../theme/app_palette.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../utils/api_error_text.dart';
import '../utils/image_header.dart';
import 'app_button.dart';
import 'app_sheet.dart';
import 'dashed_frame.dart';
import 'skeleton.dart';

typedef PhotoLoader = Future<Uint8List> Function();

/// Vignette d'une photo protégée : téléchargée avec le jeton, vérifiée par
/// ses octets d'en-tête avant d'être décodée, agrandie au toucher.
class const RemotePhotoTile({
  super.key,
  required final PhotoLoader load,
  required final String label,
  final String? caption,
}) extends StatefulWidget {
  static const unreadable = FileRejectedException.unreadableImage;

  @override
  State<RemotePhotoTile> createState() => _RemotePhotoTileState();
}

class _RemotePhotoTileState() extends State<RemotePhotoTile> {
  late Future<Uint8List> _bytes = _fetch();

  Future<Uint8List> _fetch() async {
    final bytes = await widget.load();
    if (!ImageHeaders.displayable(bytes)) {
      throw const FileRejectedException(RemotePhotoTile.unreadable);
    }
    return bytes;
  }

  void _retry() {
    setState(() {
      _bytes = _fetch();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.card,
      child: AspectRatio(
        aspectRatio: 1,
        child: FutureBuilder<Uint8List>(
          future: _bytes,
          builder: (context, snapshot) {
            final waiting = snapshot.connectionState != ConnectionState.done;
            if (!waiting && snapshot.hasError) {
              return _Failure(error: snapshot.error, onRetry: _retry);
            }
            final bytes = snapshot.data;
            if (waiting || bytes == null) {
              return Skeleton(
                kind: SkeletonKind.photo,
                bare: true,
                label: 'Chargement de ${widget.label}',
              );
            }
            return Semantics(
              image: true,
              button: true,
              label: widget.label,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image(
                    image: ResizeImage(MemoryImage(bytes), width: 480),
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => _Failure(
                      error: const FileRejectedException(
                        RemotePhotoTile.unreadable,
                      ),
                      onRetry: _retry,
                    ),
                  ),
                  Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: () => _open(context, bytes)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, Uint8List bytes) =>
      showAppSheet<void>(
        context,
        builder: (sheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            Text(widget.label, style: Theme.of(sheet).textTheme.titleMedium),
            if (widget.caption case final caption?)
              Text(caption, style: Theme.of(sheet).textTheme.bodySmall),
            ClipRRect(
              borderRadius: AppRadius.card,
              child: Image.memory(
                bytes,
                fit: BoxFit.contain,
                cacheWidth: 1600,
                semanticLabel: widget.label,
                errorBuilder: (_, _, _) =>
                    const Text(RemotePhotoTile.unreadable),
              ),
            ),
            AppButton(
              label: 'Fermer',
              style: AppButtonStyle.outline,
              onPressed: () => Navigator.of(sheet).pop(),
            ),
          ],
        ),
      );
}

class const _Failure({
  required final Object? error,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final message = switch (error) {
      FileRejectedException(:final message) => message,
      final ApiException failure => ApiErrorText.of(failure),
      _ => 'Photo indisponible',
    };
    return DashedFrame(
      color: p.border,
      fill: p.surfaceMuted,
      radius: AppRadius.md,
      padding: const EdgeInsets.all(AppSpacing.xs),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.broken_image_outlined, size: 20, color: p.textSubtle),
            Text(
              message,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            TextButton(onPressed: onRetry, child: const Text('Réessayer')),
          ],
        ),
      ),
    );
  }
}
