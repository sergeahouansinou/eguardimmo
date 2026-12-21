import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/api_exception.dart';
import '../services/file_rejected_exception.dart';
import '../services/file_sharer.dart';
import '../state/async_view_model.dart';
import '../theme/app_spacing.dart';
import '../utils/api_error_text.dart';
import '../utils/image_header.dart';
import '../widgets/app_icon_button.dart';
import '../widgets/skeleton.dart';

class const ViewerImage({
  required final String title,
  required final Future<Uint8List> Function() load,
  final String? fileName,
}) {}

/// Visionneuse plein écran : zoom au pincement, double toucher pour
/// agrandir, glissement entre les images, partage de l'image affichée.
Future<void> showImageViewer(
  BuildContext context, {
  required List<ViewerImage> images,
  int initialIndex = 0,
}) => Navigator.of(context, rootNavigator: true).push<void>(
  PageRouteBuilder<void>(
    opaque: true,
    fullscreenDialog: true,
    pageBuilder: (_, _, _) =>
        ImageViewer(images: images, initialIndex: initialIndex),
    transitionsBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

class const ImageViewer({
  super.key,
  required final List<ViewerImage> images,
  final int initialIndex = 0,
}) extends StatefulWidget {
  static const maxScale = 5.0;

  @override
  State<ImageViewer> createState() => _ImageViewerState();
}

class _ImageViewerState() extends State<ImageViewer> {
  late final PageController _pages = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;
  final Map<int, Uint8List> _loaded = {};
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _share(BuildContext context) async {
    final bytes = _loaded[_index];
    if (bytes == null) return;
    final image = widget.images[_index];
    final format = ImageHeaders.parse(bytes)?.format;
    final extension = switch (format) {
      ImageFormat.png => 'png',
      ImageFormat.webp => 'webp',
      _ => 'jpg',
    };
    await context.read<FileSharer>().share(
      bytes,
      fileName: '${image.fileName ?? image.title}.$extension',
      mimeType: format?.mimeType ?? 'image/jpeg',
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Theme(
      data: Theme.of(context).copyWith(
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(foregroundColor: Colors.white),
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pages,
              physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
              itemCount: images.length,
              onPageChanged: (index) => setState(() {
                _index = index;
                _zoomed = false;
              }),
              itemBuilder: (_, index) => _Page(
                image: images[index],
                onLoaded: (bytes) => _loaded[index] = bytes,
                onZoom: (zoomed) {
                  if (zoomed != _zoomed && index == _index) {
                    setState(() => _zoomed = zoomed);
                  }
                },
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Row(
                  children: [
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Fermer',
                      color: Colors.white,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        images.length > 1
                            ? '${images[_index].title} · ${_index + 1}/${images.length}'
                            : images[_index].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: Colors.white),
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.ios_share_rounded,
                      tooltip: 'Partager l’image',
                      color: Colors.white,
                      onPressed: () => _share(context),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Page({
  required final ViewerImage image,
  required final ValueChanged<Uint8List> onLoaded,
  required final ValueChanged<bool> onZoom,
}) extends StatefulWidget {
  @override
  State<_Page> createState() => _PageState();
}

class _PageState() extends State<_Page> {
  late Future<Uint8List> _bytes = _fetch();

  Future<Uint8List> _fetch() async {
    final bytes = await widget.image.load();
    if (!ImageHeaders.displayable(bytes)) {
      throw const FileRejectedException(FileRejectedException.unreadableImage);
    }
    widget.onLoaded(bytes);
    return bytes;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _bytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          final message = switch (error) {
            FileRejectedException(:final message) => message,
            final ApiException failure => ApiErrorText.of(failure),
            _ => AsyncViewModel.genericFailure,
          };
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message, style: const TextStyle(color: Colors.white)),
                TextButton(
                  onPressed: () => setState(() => _bytes = _fetch()),
                  child: const Text(
                    'Réessayer',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return const Center(
            child: Skeleton(
              kind: SkeletonKind.photo,
              bare: true,
              label: 'Chargement de l’image',
            ),
          );
        }
        return ZoomableImage(
          bytes: data,
          semanticLabel: widget.image.title,
          onZoom: widget.onZoom,
        );
      },
    );
  }
}

/// Image affichée en entier, zoomable au pincement (jusqu'à 500 %) et par
/// double toucher. [onZoom] signale si l'image est agrandie.
class const ZoomableImage({
  super.key,
  required final Uint8List bytes,
  required final String semanticLabel,
  final ValueChanged<bool>? onZoom,
}) extends StatefulWidget {
  @override
  State<ZoomableImage> createState() => _ZoomableImageState();
}

class _ZoomableImageState() extends State<ZoomableImage> {
  final _controller = TransformationController();
  Offset _tap = Offset.zero;

  @override
  void initState() {
    super.initState();
    _controller.addListener(
      () => widget.onZoom?.call(_controller.value.getMaxScaleOnAxis() > 1.01),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_controller.value.getMaxScaleOnAxis() > 1.01) {
      _controller.value = Matrix4.identity();
      return;
    }
    const scale = 2.5;
    _controller.value = Matrix4.identity()
      ..translateByDouble(-_tap.dx * (scale - 1), -_tap.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) => _tap = details.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _controller,
        maxScale: ImageViewer.maxScale,
        child: Center(
          child: Image.memory(
            widget.bytes,
            fit: BoxFit.contain,
            semanticLabel: widget.semanticLabel,
            gaplessPlayback: true,
          ),
        ),
      ),
    );
  }
}
