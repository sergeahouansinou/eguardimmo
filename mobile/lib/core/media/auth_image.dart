import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_exception.dart';
import '../services/file_rejected_exception.dart';
import '../state/async_view_model.dart';
import '../theme/app_palette.dart';
import '../utils/api_error_text.dart';
import '../widgets/skeleton.dart';
import 'image_viewer.dart';
import 'media_repository.dart';

/// Image protégée de l'API : téléchargée avec le jeton, vérifiée par ses
/// octets d'en-tête, gardée en cache mémoire et disque. Pendant le
/// chargement, un squelette ; en cas d'échec, [fallback] ou une pastille
/// « Réessayer ». Avec [zoomable], un toucher ouvre la visionneuse plein
/// écran (zoom au pincement).
class const AuthImage({
  super.key,
  required final String path,
  required final String semanticLabel,
  final double? width,
  final double? height,
  final BoxFit fit = BoxFit.cover,
  final BorderRadius? borderRadius,
  final bool zoomable = false,
  final String? viewerTitle,
  final Widget? fallback,
  final int? cacheWidth,
}) extends StatefulWidget {
  @override
  State<AuthImage> createState() => _AuthImageState();
}

class _AuthImageState() extends State<AuthImage> {
  Future<Uint8List>? _future;
  Uint8List? _bytes;
  MediaRepository? _repository;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository = context.read<MediaRepository>();
    if (!identical(repository, _repository)) {
      _repository = repository;
      _start();
    }
  }

  @override
  void didUpdateWidget(AuthImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _start();
  }

  void _start() {
    final repository = _repository!;
    _bytes = repository.peekImage(widget.path);
    _future = _bytes == null ? repository.image(widget.path) : null;
  }

  void _retry() {
    setState(() {
      _repository!.forget(widget.path);
      _start();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final Widget content = bytes != null
        ? _picture(bytes)
        : FutureBuilder<Uint8List>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasError) return _failure(snapshot.error);
              final data = snapshot.data;
              if (data == null) {
                return Skeleton(
                  kind: SkeletonKind.photo,
                  bare: true,
                  label: 'Chargement de ${widget.semanticLabel}',
                );
              }
              return _picture(data);
            },
          );
    final sized = SizedBox(
      width: widget.width,
      height: widget.height,
      child: content,
    );
    final radius = widget.borderRadius;
    return radius == null
        ? sized
        : ClipRRect(borderRadius: radius, child: sized);
  }

  Widget _picture(Uint8List bytes) {
    final image = Image.memory(
      bytes,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      cacheWidth: widget.cacheWidth,
      gaplessPlayback: true,
      semanticLabel: widget.semanticLabel,
      errorBuilder: (_, _, _) => _failure(
        const FileRejectedException(FileRejectedException.unreadableImage),
      ),
    );
    if (!widget.zoomable) return image;
    return Semantics(
      button: true,
      label: 'Agrandir ${widget.semanticLabel}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => showImageViewer(
          context,
          images: [
            ViewerImage(
              title: widget.viewerTitle ?? widget.semanticLabel,
              load: () async => bytes,
              fileName: widget.semanticLabel,
            ),
          ],
        ),
        child: image,
      ),
    );
  }

  Widget _failure(Object? error) {
    if (widget.fallback case final fallback?) return fallback;
    final p = context.palette;
    final message = switch (error) {
      FileRejectedException(:final message) => message,
      final ApiException failure => ApiErrorText.of(failure),
      _ => AsyncViewModel.genericFailure,
    };
    final small =
        (widget.width ?? double.infinity) < 96 ||
        (widget.height ?? double.infinity) < 96;
    return ColoredBox(
      color: p.surfaceMuted,
      child: Semantics(
        button: true,
        label: 'Réessayer : $message',
        excludeSemantics: true,
        child: InkWell(
          onTap: _retry,
          child: Center(
            child: small
                ? Icon(Icons.refresh_rounded, size: 18, color: p.textSubtle)
                : Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.broken_image_outlined,
                          size: 22,
                          color: p.textSubtle,
                        ),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                        Text(
                          'Réessayer',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: p.link,
                                decoration: TextDecoration.underline,
                              ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
