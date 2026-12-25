import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/file_rejected_exception.dart';
import '../state/async_view_model.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/tokens.dart';
import '../widgets/app_icon_button.dart';
import '../widgets/inline_message.dart';
import '../widgets/skeleton.dart';
import 'pdf_renderer.dart';

/// Aperçu d'un PDF : pages qui défilent, zoom au pincement ou par les
/// boutons (100 % à 400 %), numéro de page courant. Le rendu est celui du
/// système, page par page, à la demande.
class const PdfPreview({super.key, required final Uint8List bytes})
    extends StatefulWidget {
  static const zoomSteps = [1.0, 1.5, 2.0, 3.0, 4.0];
  static const pageGap = AppSpacing.sm;

  @override
  State<PdfPreview> createState() => _PdfPreviewState();
}

class _PdfPreviewState() extends State<PdfPreview> {
  late final PdfRenderer _renderer = context.read<PdfRenderer>();
  late final Future<PdfFile> _open = _renderer.open(widget.bytes);
  PdfFile? _pdf;
  final _vertical = ScrollController();
  final _horizontal = ScrollController();
  final Map<String, Future<Uint8List>> _renders = {};
  final Map<int, Offset> _pointers = {};
  double _scale = 1;
  double _pinchBase = 1;
  double? _pinchStart;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _open.then((pdf) {
      if (!mounted) {
        _renderer.close(pdf);
        return;
      }
      setState(() => _pdf = pdf);
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _vertical.dispose();
    _horizontal.dispose();
    final pdf = _pdf;
    if (pdf != null) _renderer.close(pdf);
    super.dispose();
  }

  void _zoomTo(double value, Size viewport) {
    final next = value.clamp(1.0, PdfPreview.zoomSteps.last);
    if ((next - _scale).abs() < 0.001) return;
    final ratio = next / _scale;
    final centerX = _horizontal.hasClients
        ? _horizontal.offset + viewport.width / 2
        : 0.0;
    final centerY = _vertical.hasClients
        ? _vertical.offset + viewport.height / 2
        : 0.0;
    setState(() => _scale = next);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void follow(ScrollController c, double center, double extent) {
        if (!c.hasClients) return;
        c.jumpTo(
          (center * ratio - extent / 2).clamp(0, c.position.maxScrollExtent),
        );
      }

      follow(_horizontal, centerX, viewport.width);
      follow(_vertical, centerY, viewport.height);
    });
  }

  void _step(int direction, Size viewport) {
    const steps = PdfPreview.zoomSteps;
    final index = direction > 0
        ? steps.indexWhere((s) => s > _scale + 0.001)
        : steps.lastIndexWhere((s) => s < _scale - 0.001);
    if (index >= 0) _zoomTo(steps[index], viewport);
  }

  void _pinch(PointerEvent event, Size viewport) {
    _pointers[event.pointer] = event.position;
    if (_pointers.length != 2) return;
    final [a, b] = _pointers.values.toList();
    final distance = (a - b).distance;
    if (_pinchStart == null) {
      _pinchStart = max(distance, 1);
      _pinchBase = _scale;
      setState(() {});
      return;
    }
    _zoomTo(_pinchBase * distance / _pinchStart!, viewport);
  }

  void _release(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2 && _pinchStart != null) {
      setState(() => _pinchStart = null);
    }
  }

  Future<Uint8List> _render(PdfFile pdf, int index, int pixels) =>
      _renders.putIfAbsent('$index@$pixels', () {
        if (_renders.length > 10) _renders.remove(_renders.keys.first);
        return _renderer.renderPage(pdf, index, width: pixels);
      });

  void _track(PdfFile pdf, double width, double offset) {
    var top = 0.0;
    var current = 0;
    for (var i = 0; i < pdf.pageCount; i++) {
      final height = _pageHeight(pdf, i, width) + PdfPreview.pageGap;
      if (offset < top + height / 2) break;
      top += height;
      current = i + 1 < pdf.pageCount ? i + 1 : i;
    }
    if (current != _page) setState(() => _page = current);
  }

  double _pageHeight(PdfFile pdf, int index, double width) {
    final size = pdf.pageSizes[index];
    return size.width <= 0 ? width * 1.41 : width * size.height / size.width;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PdfFile>(
      future: _open,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            child: InlineMessage(
              message: error is FileRejectedException
                  ? error.message
                  : AsyncViewModel.genericFailure,
            ),
          );
        }
        final pdf = snapshot.data;
        if (pdf == null) {
          return const Skeleton(
            kind: SkeletonKind.document,
            label: 'Préparation du document',
          );
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final viewport = constraints.biggest;
            return Column(
              children: [
                Expanded(child: _pages(pdf, viewport)),
                _Controls(
                  page: _page + 1,
                  pages: pdf.pageCount,
                  scale: _scale,
                  onZoomOut: () => _step(-1, viewport),
                  onZoomIn: () => _step(1, viewport),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _pages(PdfFile pdf, Size viewport) {
    final p = context.palette;
    final width = viewport.width - AppSpacing.screenGutter * 2;
    final shown = width * _scale;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final tier = _scale <= 1.25
        ? 1
        : _scale <= 2.5
        ? 2
        : 4;
    final pixels = min((width * dpr * tier).round(), 2400);
    return Listener(
      onPointerDown: (e) => _pinch(e, viewport),
      onPointerMove: (e) => _pinch(e, viewport),
      onPointerUp: _release,
      onPointerCancel: _release,
      child: ColoredBox(
        color: p.surfaceMuted,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollUpdateNotification &&
                n.metrics.axis == Axis.vertical) {
              _track(pdf, shown, n.metrics.pixels);
            }
            return false;
          },
          child: SingleChildScrollView(
            controller: _horizontal,
            scrollDirection: Axis.horizontal,
            physics: _scale > 1 && _pinchStart == null
                ? const ClampingScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            child: SizedBox(
              width: shown + AppSpacing.screenGutter * 2,
              child: ListView.separated(
                controller: _vertical,
                physics: _pinchStart == null
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.screenGutter),
                itemCount: pdf.pageCount,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: PdfPreview.pageGap),
                itemBuilder: (context, index) => _PageImage(
                  key: ValueKey('$index@$pixels'),
                  index: index,
                  width: shown,
                  height: _pageHeight(pdf, index, shown),
                  render: _render(pdf, index, pixels),
                  label: 'Page ${index + 1} sur ${pdf.pageCount}',
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _PageImage({
  super.key,
  required final int index,
  required final double width,
  required final double height,
  required final Future<Uint8List> render,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: p.border),
        ),
        child: FutureBuilder<Uint8List>(
          future: render,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  PdfRenderer.unreadable,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: EgTokens.lightTextMuted),
                ),
              );
            }
            if (data == null) {
              return const Skeleton(
                kind: SkeletonKind.document,
                bare: true,
                label: 'Chargement de la page',
              );
            }
            return Semantics(
              image: true,
              label: label,
              child: Image.memory(
                data,
                fit: BoxFit.fill,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                filterQuality: ui.FilterQuality.medium,
              ),
            );
          },
        ),
      ),
    );
  }
}

class const _Controls({
  required final int page,
  required final int pages,
  required final double scale,
  required final VoidCallback onZoomOut,
  required final VoidCallback onZoomIn,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = Theme.of(context).textTheme.labelMedium;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.navBackground,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenGutter,
        ),
        child: SizedBox(
          height: AppSpacing.headerBarHeight,
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text('Page $page sur $pages', style: style),
                ),
              ),
              AppIconButton(
                icon: Icons.remove_rounded,
                tooltip: 'Réduire le zoom',
                onPressed: scale > 1.001 ? onZoomOut : null,
              ),
              SizedBox(
                width: 52,
                child: Text(
                  '${(scale * 100).round()} %',
                  textAlign: TextAlign.center,
                  style: style,
                ),
              ),
              AppIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Agrandir le zoom',
                onPressed: scale < PdfPreview.zoomSteps.last - 0.001
                    ? onZoomIn
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
