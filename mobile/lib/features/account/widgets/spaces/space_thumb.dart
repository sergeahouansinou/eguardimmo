import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/planche/planche.dart';

/// Miniature `.thumb` : dégradé #EDF5F7 → #DCE9ED et pictogramme maison tracé
/// au trait (viewBox 24, trait 1,4, teal à 75 %).
class const SpaceThumb({
  super.key,
  final double size = 36,
  final double radius = 10,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: const Alignment(-.34, -1),
            end: const Alignment(.34, 1),
            colors: [
              EgBrightness.pick(
                const Color(0xFFEDF5F7),
                EgTokens.darkActionSubtle,
              ),
              EgBrightness.pick(
                const Color(0xFFDCE9ED),
                EgTokens.darkBorderDefault,
              ),
            ],
          ),
        ),
        child: SizedBox.square(
          dimension: size * .46,
          child: const CustomPaint(painter: _HousePainter()),
        ),
      ),
    );
  }
}

class const _HousePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 24;
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * unit
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = PlancheColors.accent.withValues(alpha: .75);
    Offset at(double x, double y) => Offset(x * unit, y * unit);
    final roof = Path()
      ..moveTo(3 * unit, 10.5 * unit)
      ..lineTo(12 * unit, 3 * unit)
      ..lineTo(21 * unit, 10.5 * unit);
    final wall = Path()
      ..moveTo(5 * unit, 9.2 * unit)
      ..lineTo(5 * unit, 20 * unit)
      ..lineTo(10.4 * unit, 20 * unit);
    final leaf = Path()
      ..moveTo(12.4 * unit, 20.6 * unit)
      ..cubicTo(
        12.4 * unit,
        16.6 * unit,
        14.9 * unit,
        14.2 * unit,
        19.6 * unit,
        14.2 * unit,
      )
      ..cubicTo(
        19.6 * unit,
        18.7 * unit,
        17.1 * unit,
        20.6 * unit,
        12.4 * unit,
        20.6 * unit,
      )
      ..close();
    final vein = Path()
      ..moveTo(12.4 * unit, 20.6 * unit)
      ..cubicTo(
        13.6 * unit,
        18.7 * unit,
        14.9 * unit,
        17.6 * unit,
        16.6 * unit,
        16.7 * unit,
      );
    canvas
      ..drawPath(roof, pen)
      ..drawPath(wall, pen)
      ..drawLine(at(19, 9.2), at(19, 11.8), pen)
      ..drawPath(leaf, pen)
      ..drawPath(vein, pen);
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}
