import 'package:flutter/material.dart';

import '../../ui/ag_glyph.dart';
import '../../ui/ag_style.dart';
import '../../ui/ag_svg_path.dart';
import '../../units/widgets/ag_extra_icons.dart';
import '../models/property_kind.dart';
import 'lot_icons.dart';

/// Vignette de 44 px d'un type de propriété : maison à feuille pour les
/// logements et locaux, pictogramme gris pour parking, garage, cave, terrain.
class const PropertyTypeArt({
  super.key,
  required final PropertyArt art,
  Color? glyphColor,
}) extends StatelessWidget {
  final Color? _glyphColor = glyphColor;
  Color get glyphColor => _glyphColor ?? AgColors.text2;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 44,
    child: Center(
      child: switch (art) {
        PropertyArt.house => const SizedBox.square(
          dimension: 40,
          child: CustomPaint(painter: _HousePainter()),
        ),
        PropertyArt.parking => Icon(
          LotIcons.parking,
          size: 24,
          color: glyphColor,
        ),
        PropertyArt.garage => AgGlyph(
          AgGlyphs.garage,
          size: 24,
          color: glyphColor,
        ),
        PropertyArt.cellar => Icon(
          AgExtraIcons.cellar,
          size: 24,
          color: glyphColor,
        ),
        PropertyArt.land => AgGlyph(
          AgGlyphs.terrain,
          size: 24,
          color: glyphColor,
        ),
      },
    ),
  );
}

class const _HousePainter() extends CustomPainter {
  static const _strokes = [
    'M3 10.5 12 3l9 7.5',
    'M5 9.2V20h5.4',
    'M19 9.2v2.6',
    'M12.4 20.6c0-4 2.5-6.4 7.2-6.4 0 4.5-2.5 6.4-7.2 6.4z',
    'M12.4 20.6c1.2-1.9 2.5-3 4.2-3.9',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (final stroke in _strokes) {
      path.addPath(parseSvgPath(stroke), Offset.zero);
    }
    canvas
      ..scale(size.width / 24)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = AgColors.accent.withValues(alpha: .75),
      );
  }

  @override
  bool shouldRepaint(_HousePainter old) => false;
}
