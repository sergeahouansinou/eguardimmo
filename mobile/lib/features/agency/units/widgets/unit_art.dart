import 'package:flutter/material.dart';

import '../../../../core/media/auth_image.dart';
import '../../ui/ag_style.dart';
import '../../ui/ag_svg_path.dart';
import '../models/unit_row_display.dart';
import 'ag_extra_icons.dart';

/// Vignette de 44 px : photo de couverture, sinon pictogramme du lot (maison
/// feuillue pour un logement ou un local, pastille d'icône pour les annexes).
class const UnitThumb({
  super.key,
  required final UnitArtKind kind,
  final String? photoPath,
  final String label = '',
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final art = switch (kind) {
      UnitArtKind.house => const _HouseArt(),
      UnitArtKind.parking => const _Tile(AgExtraIcons.parkingSign),
      UnitArtKind.cellar => const _Tile(AgExtraIcons.cellar),
    };
    final path = photoPath;
    if (path == null) return art;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox.square(
          dimension: 44,
          child: AuthImage(
            path: path,
            semanticLabel: label,
            width: 44,
            height: 44,
            cacheWidth: 132,
            fallback: art,
          ),
        ),
      ),
    );
  }
}

class const _Tile(final IconData icon) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AgColors.accentTint,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, size: 22, color: AgColors.accentDark),
  );
}

class const _HouseArt() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: const Alignment(-.35, -1),
        end: const Alignment(.35, 1),
        colors: [AgColors.chipSelected, AgColors.thumbEnd],
      ),
      borderRadius: BorderRadius.circular(10),
    ),
    child: const SizedBox.square(
      dimension: 20,
      child: CustomPaint(painter: _HousePainter()),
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
    canvas.scale(size.width / 24);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AgColors.accent.withValues(alpha: .75);
    for (final stroke in _strokes) {
      canvas.drawPath(parseSvgPath(stroke), paint);
    }
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}

/// Pictogramme « surface » (flèches d'agrandissement), absent de la police.
class const SurfaceGlyph({super.key, final double size = 14, Color? color})
    extends StatelessWidget {
  final Color? _color = color;
  Color get color => _color ?? AgColors.muted;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _SurfacePainter(color)),
    ),
  );
}

class const _SurfacePainter(final Color color) extends CustomPainter {
  static const _strokes = [
    'M14 4h6v6',
    'M20 4l-6 6',
    'M10 20H4v-6',
    'M4 20l6-6',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    for (final stroke in _strokes) {
      canvas.drawPath(parseSvgPath(stroke), paint);
    }
  }

  @override
  bool shouldRepaint(_SurfacePainter old) => old.color != color;
}
