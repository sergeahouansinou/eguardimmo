import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/documents/pdf_renderer.dart';
import '../../../../../core/services/file_rejected_exception.dart';
import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../kit/kit_buttons.dart';
import '../../../kit/kit_style.dart';
import '../../models/lease_attestation.dart';

/// Carte de l'aperçu PDF (.pdf) : en-tête de fichier, bouton de zoom et page
/// rendue par le système dans une zone de 516 px.
class const AttestationPdfCard({
  super.key,
  required final LeaseAttestation attestation,
  required final Uint8List bytes,
}) extends StatefulWidget {
  static const zoomIn = IconData(0xf8ac, fontFamily: 'AuthIcons');
  static const zoomOut = IconData(0xf8ad, fontFamily: 'AuthIcons');
  static const viewport = 516.0;
  static const zoomFactor = 1.75;

  @override
  State<AttestationPdfCard> createState() => _AttestationPdfCardState();
}

class _AttestationPdfCardState() extends State<AttestationPdfCard> {
  late final PdfRenderer _renderer = context.read<PdfRenderer>();
  Future<PdfFile>? _file;
  PdfFile? _opened;
  bool _zoomed = false;
  final Map<int, Future<Uint8List>> _pages = {};

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void didUpdateWidget(AttestationPdfCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.bytes, widget.bytes)) {
      _closeOpened();
      _pages.clear();
      _open();
    }
  }

  void _open() {
    final future = _renderer.open(widget.bytes);
    _file = future;
    future.then(
      (pdf) {
        if (!mounted || _file != future) {
          _renderer.close(pdf);
          return;
        }
        setState(() => _opened = pdf);
      },
      onError: (_) {
        if (mounted) setState(() {});
      },
    );
  }

  void _closeOpened() {
    final pdf = _opened;
    _opened = null;
    if (pdf != null) _renderer.close(pdf);
  }

  @override
  void dispose() {
    _file = null;
    _closeOpened();
    super.dispose();
  }

  Future<Uint8List> _render(PdfFile pdf, int pixels) => _pages.putIfAbsent(
    pixels,
    () => _renderer.renderPage(pdf, 0, width: pixels),
  );

  @override
  Widget build(BuildContext context) {
    final attestation = widget.attestation;
    final pdf = _opened;
    final meta = [
      if (pdf != null) '${pdf.pageCount} page${pdf.pageCount > 1 ? 's' : ''}',
      Formatters.fileSize(widget.bytes.length),
      'émise le ${Formatters.dateLong(attestation.issuedAt)}',
    ].join(' · ');
    return Semantics(
      container: true,
      label: 'Aperçu PDF de ${attestation.fileName}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: EgBrightness.pick(
            const Color(0xFFF0F4F5),
            EgTokens.darkBgMuted,
          ),
          border: Border.symmetric(
            horizontal: BorderSide(color: KitColors.border),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: KitColors.card,
                border: Border(bottom: BorderSide(color: KitColors.border)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  KitLayout.gutter,
                  8,
                  KitLayout.gutter - 16,
                  8,
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    const _PdfBadge(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            attestation.fileName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              height: 20 / 15,
                              fontWeight: FontWeight.w600,
                              color: KitColors.text,
                            ),
                          ),
                          Text(meta, style: KitText.sub),
                        ],
                      ),
                    ),
                    KitIconButton(
                      icon: _zoomed
                          ? AttestationPdfCard.zoomOut
                          : AttestationPdfCard.zoomIn,
                      tooltip: _zoomed ? 'Ajuster à la page' : 'Agrandir',
                      color: KitColors.accentDark,
                      size: 20,
                      onPressed: pdf == null
                          ? null
                          : () => setState(() => _zoomed = !_zoomed),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(
              height: AttestationPdfCard.viewport,
              child: pdf == null ? _waiting() : _paper(pdf),
            ),
          ],
        ),
      ),
    );
  }

  Widget _waiting() => FutureBuilder<PdfFile>(
    future: _file,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        final error = snapshot.error;
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              error is FileRejectedException
                  ? error.message
                  : PdfRenderer.unreadable,
              textAlign: TextAlign.center,
              style: KitText.sub,
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    },
  );

  Widget _paper(PdfFile pdf) {
    final size = pdf.pageSizes.isEmpty
        ? const Size(595, 842)
        : pdf.pageSizes[0];
    return LayoutBuilder(
      builder: (context, box) {
        final fit = box.maxWidth - 2 * KitLayout.gutter;
        final width = _zoomed ? fit * AttestationPdfCard.zoomFactor : fit;
        final height = width * size.height / size.width;
        final pixels = (width * MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(200, 3000);
        final page = SizedBox(
          width: width,
          height: height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: KitColors.card,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x470B2E38),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: FutureBuilder<Uint8List>(
              future: _render(pdf, pixels),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return Image.memory(
                    snapshot.data!,
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                    semanticLabel: 'Première page de l’attestation',
                  );
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(PdfRenderer.unreadable, style: KitText.sub),
                  );
                }
                return const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                );
              },
            ),
          ),
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: KitLayout.gutter,
            vertical: 10,
          ),
          child: _zoomed
              ? SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: page,
                )
              : page,
        );
      },
    );
  }
}

class const _PdfBadge() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 30,
      height: 36,
      padding: const EdgeInsets.only(bottom: 4),
      alignment: Alignment.bottomCenter,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(3),
          topRight: Radius.circular(9),
          bottomLeft: Radius.circular(3),
          bottomRight: Radius.circular(3),
        ),
        border: Border.all(color: KitColors.accent, width: 1.5),
      ),
      child: Text(
        'PDF',
        style: TextStyle(
          fontSize: 9,
          height: 10 / 9,
          fontWeight: FontWeight.w700,
          color: KitColors.accent,
        ),
      ),
    ),
  );
}
