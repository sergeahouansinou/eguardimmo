import 'dart:convert';
import 'dart:typed_data';

import 'pdf_image.dart';
import 'pdf_text.dart';

enum PdfTone(final String color) {
  ink('0.07 0.09 0.11'),
  muted('0.40 0.44 0.48'),
  danger('0.75 0.15 0.15'),
  success('0.10 0.47 0.25'),
  warning('0.70 0.42 0.02'),
}

class _Page() {
  final StringBuffer content = StringBuffer();
  final Map<int, PdfImage> images = {};
}

/// Compositeur de PDF A4 minimal : texte courant (Helvetica), filets, images
/// et pagination automatique. Le document est produit sur l'appareil, sans
/// service tiers ni bibliothèque.
class PdfComposer({final String footer = ''}) {
  static const pageWidth = 595.0;
  static const pageHeight = 842.0;
  static const margin = 48.0;
  static const contentWidth = pageWidth - 2 * margin;
  static const _bottom = 56.0;

  final List<_Page> _pages = [_Page()];
  final List<PdfImage> _images = [];
  double _y = pageHeight - margin;

  int get pageCount => _pages.length;

  _Page get _page => _pages.last;

  void _newPage() {
    _pages.add(_Page());
    _y = pageHeight - margin;
  }

  void _ensure(double height) {
    if (_y - height < _bottom) _newPage();
  }

  void space(double height) {
    _y -= height;
    if (_y < _bottom) _newPage();
  }

  void text(
    String value, {
    double size = 10,
    bool bold = false,
    PdfTone tone = PdfTone.ink,
    double indent = 0,
    double after = 2,
  }) {
    final lead = size * 1.35;
    final lines = PdfText.wrap(value, size, contentWidth - indent, bold: bold);
    for (final line in lines) {
      _ensure(lead);
      _y -= lead;
      if (line.isNotEmpty) {
        _page.content.write(
          'BT /${bold ? 'F2' : 'F1'} ${_n(size)} Tf ${tone.color} rg '
          '${_n(margin + indent)} ${_n(_y)} Td ${PdfText.hex(line)} Tj ET\n',
        );
      }
    }
    _y -= after;
  }

  void rule() {
    _ensure(8);
    _y -= 4;
    _page.content.write(
      '0.80 0.82 0.84 RG 0.6 w ${_n(margin)} ${_n(_y)} m '
      '${_n(pageWidth - margin)} ${_n(_y)} l S\n',
    );
    _y -= 4;
  }

  /// Image alignée à gauche, ramenée dans [maxWidth] × [maxHeight].
  void image(PdfImage image, {double maxWidth = 200, double maxHeight = 150}) {
    final scale = [
      maxWidth / image.width,
      maxHeight / image.height,
      1.0,
    ].reduce((a, b) => a < b ? a : b);
    final width = image.width * scale;
    final height = image.height * scale;
    _ensure(height + 4);
    _y -= height;
    _place(image, margin, _y, width, height);
    _y -= 6;
  }

  /// Rangée de vignettes de même hauteur, [perRow] par ligne.
  void gallery(List<PdfImage> photos, {int perRow = 3, double height = 110}) {
    const gap = 8.0;
    final cell = (contentWidth - gap * (perRow - 1)) / perRow;
    for (var start = 0; start < photos.length; start += perRow) {
      _ensure(height + 4);
      _y -= height;
      var x = margin;
      for (final photo in photos.skip(start).take(perRow)) {
        final scale = [
          cell / photo.width,
          height / photo.height,
        ].reduce((a, b) => a < b ? a : b);
        _place(photo, x, _y, photo.width * scale, photo.height * scale);
        x += cell + gap;
      }
      _y -= 6;
    }
  }

  void _place(PdfImage image, double x, double y, double w, double h) {
    var index = _images.indexWhere((known) => identical(known, image));
    if (index < 0) {
      _images.add(image);
      index = _images.length - 1;
    }
    _page.images[index] = image;
    _page.content.write(
      'q ${_n(w)} 0 0 ${_n(h)} ${_n(x)} ${_n(y)} cm /Im$index Do Q\n',
    );
  }

  Uint8List build() {
    final total = _pages.length;
    for (var i = 0; i < total; i++) {
      final label = '${footer.isEmpty ? '' : '$footer · '}Page ${i + 1}/$total';
      _pages[i].content.write(
        'BT /F1 8 Tf 0.40 0.44 0.48 rg ${_n(margin)} 30 Td '
        '${PdfText.hex(label)} Tj ET\n',
      );
    }
    final objects = <List<int>>[];
    const firstImage = 5;
    final pageStart = firstImage + _images.length;
    final kids = [for (var i = 0; i < total; i++) '${pageStart + i * 2} 0 R']
        .join(' ');
    objects
      ..add(ascii.encode('<< /Type /Catalog /Pages 2 0 R >>'))
      ..add(ascii.encode('<< /Type /Pages /Kids [$kids] /Count $total >>'))
      ..add(
        ascii.encode(
          '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
        ),
      )
      ..add(
        ascii.encode(
          '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>',
        ),
      );
    for (final image in _images) {
      objects.add(
        _stream(
          '<< /Type /XObject /Subtype /Image /Width ${image.width} '
          '/Height ${image.height} /ColorSpace ${image.colorSpace} '
          '/BitsPerComponent 8 /Filter ${image.filter}',
          image.data,
        ),
      );
    }
    for (var i = 0; i < total; i++) {
      final page = _pages[i];
      final xobjects = [
        for (final index in page.images.keys)
          '/Im$index ${firstImage + index} 0 R',
      ].join(' ');
      objects
        ..add(
          ascii.encode(
            '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${_n(pageWidth)} ${_n(pageHeight)}] '
            '/Resources << /Font << /F1 3 0 R /F2 4 0 R >> /XObject << $xobjects >> >> '
            '/Contents ${pageStart + i * 2 + 1} 0 R >>',
          ),
        )
        ..add(
          _stream(
            '<<',
            Uint8List.fromList(latin1.encode(page.content.toString())),
          ),
        );
    }
    final out = BytesBuilder();
    final offsets = <int>[];
    out.add(ascii.encode('%PDF-1.4\n'));
    for (var i = 0; i < objects.length; i++) {
      offsets.add(out.length);
      out
        ..add(ascii.encode('${i + 1} 0 obj\n'))
        ..add(objects[i])
        ..add(ascii.encode('\nendobj\n'));
    }
    final xref = out.length;
    out.add(
      ascii.encode('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n'),
    );
    for (final offset in offsets) {
      out.add(ascii.encode('${offset.toString().padLeft(10, '0')} 00000 n \n'));
    }
    out.add(
      ascii.encode(
        'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n',
      ),
    );
    return out.toBytes();
  }

  static List<int> _stream(String dictionaryStart, Uint8List data) {
    final head = ascii.encode(
      '$dictionaryStart /Length ${data.length} >>\nstream\n',
    );
    return [...head, ...data, ...ascii.encode('\nendstream')];
  }

  static String _n(double value) => value.toStringAsFixed(2);
}
