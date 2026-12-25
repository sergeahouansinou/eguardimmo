import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import '../../../core/theme/tokens.dart';
import 'space_style.dart';

/// Vignette d'un bien : dégradé de la maquette et pictogramme de maison
/// (les photos ne sont pas servies par l'API des espaces).
class const SpThumb({
  super.key,
  final double size = 72,
  final double radius = 10,
  final double glyph = .4,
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
            begin: const Alignment(-.3, -1),
            end: const Alignment(.3, 1),
            colors: [HomeColors.thumbTop, HomeColors.thumbBottom],
          ),
        ),
        child: SpHouse(size: size * glyph),
      ),
    );
  }
}

/// Bandeau de tête d'une fiche de bien : aplat et grand pictogramme.
class const SpHero({super.key, final double height = 190})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: height,
        width: double.infinity,
        alignment: Alignment.center,
        color: EgBrightness.pick(
          const Color(0xFFDCE9ED),
          EgTokens.darkBorderDefault,
        ),
        child: const SpHouse(size: 60),
      ),
    );
  }
}

class const SpHouse({super.key, required final double size})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: const CustomPaint(painter: _HousePainter()),
  );
}

class const _HousePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = HomeColors.accent.withValues(alpha: .75);
    canvas
      ..drawPath(
        Path()
          ..moveTo(3, 10.5)
          ..lineTo(12, 3)
          ..lineTo(21, 10.5),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(5, 9.2)
          ..lineTo(5, 20)
          ..lineTo(10.4, 20),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(19, 9.2)
          ..lineTo(19, 11.8),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(12.4, 20.6)
          ..relativeCubicTo(0, -4, 2.5, -6.4, 7.2, -6.4)
          ..relativeCubicTo(0, 4.5, -2.5, 6.4, -7.2, 6.4)
          ..close(),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(12.4, 20.6)
          ..relativeCubicTo(1.2, -1.9, 2.5, -3, 4.2, -3.9),
        paint,
      );
  }

  @override
  bool shouldRepaint(_HousePainter old) => false;
}
