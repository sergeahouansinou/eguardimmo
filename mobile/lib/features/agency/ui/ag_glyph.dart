import 'package:flutter/widgets.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'ag_svg_path.dart';

/// Pictogrammes de la famille eGuardImmo sans équivalent dans la police
/// d'icônes : tracés repris des planches (grille 24, trait 1,75).
enum AgGlyphs(
  final int code,
  final List<String> strokes, [
  final List<String> solids = const [],
]) {
  map(0xe01b, [
    'M3.5 6.5 9 4l6 2.5L20.5 4v13.5L15 20l-6-2.5-5.5 2.5Z',
    'M9 4v13.5',
    'M15 6.5V20',
  ]),
  box(0xe010, [
    'M12 3l8.5 4.5v9L12 21l-8.5-4.5v-9Z',
    'M12 12v9',
    'M3.5 7.5 12 3l8.5 4.5L12 12Z',
  ]),
  documentTransfer(0xe011, [
    'M6 3H15A5 5 0 0 1 20 8V19A2 2 0 0 1 18 21H6A2 2 0 0 1 4 19V5A2 2 0 0 1 6 3Z',
    'M12 12v9',
    'M7 8.6 9 6.6l2 2',
    'M13 7l2 2 2-2',
  ]),
  garage(0xe015, [
    'M7 12V5a2 2 0 0 1 2-2h4a4 4 0 0 1 4 4v5Z',
    'M3 12.5h18',
    'M3 20.5h18',
    'M5 12.5v8',
    'M9.7 12.5v8',
    'M14.3 12.5v8',
    'M19 12.5v8',
    'M10.1 9.7C10.1 7.33 11.53 5.9 13.9 5.9C13.9 8.28 12.47 9.7 10.1 9.7Z',
  ]),
  terrain(0xe0a4, [
    'M6.5 13h11L21 20.5H3Z',
    'M12 16.5V8.5',
    'M12.1 8.8C12.1 5.3 14.2 3.2 17.7 3.2C17.7 6.7 15.6 8.8 12.1 8.8Z',
  ]),
  kitchen(0xe02c, [
    'M5.5 11h13v5.5a4 4 0 0 1-4 4h-5a4 4 0 0 1-4-4Z',
    'M3.5 11h17',
    'M3 14.5h2.5',
    'M18.5 14.5H21',
    'M8.5 8c-1-1.2 1-2.3 0-3.8',
    'M12 8c-1-1.2 1-2.3 0-3.8',
    'M15.5 8c-1-1.2 1-2.3 0-3.8',
  ]),
  works(
    0xe03e,
    [
      'M2.5 17h19',
      'M4.5 17v4',
      'M19.5 17v4',
      'M7.5 17 4.8 11l4-4.5',
      'M8.3 5 12.5 3l4 5.5-6.5 2.5Z',
    ],
    [
      'M16.2 14.5C16.2 12.88 17.18 11.9 18.8 11.9C18.8 13.52 17.82 14.5 16.2 14.5Z',
    ],
  );

  static AgGlyphs? byCode(int code) {
    for (final glyph in values) {
      if (glyph.code == code) return glyph;
    }
    return null;
  }

  Path get path {
    final p = Path();
    for (final stroke in strokes) {
      p.addPath(parseSvgPath(stroke), Offset.zero);
    }
    return p;
  }

  Path get solidPath {
    final p = Path();
    for (final solid in solids) {
      p.addPath(parseSvgPath(solid), Offset.zero);
    }
    return p;
  }
}

class const AgGlyph(
  final AgGlyphs glyph, {
  super.key,
  final double size = 20,
  Color? color,
}) extends StatelessWidget {
  final Color? _color = color;
  Color get color =>
      _color ??
      EgBrightness.pick(const Color(0xFF1A6F84), EgTokens.darkActionOnSubtle);

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _GlyphPainter(glyph.path, glyph.solidPath, color),
      ),
    ),
  );
}

class const _GlyphPainter(final Path path, final Path solid, final Color color)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.75
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    canvas.drawPath(
      solid,
      Paint()
        ..style = PaintingStyle.fill
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.path != path || old.solid != solid || old.color != color;
}
