import 'package:flutter/material.dart';

import 'home_style.dart';

/// Vignette d'annonce sans photo : dégradé clair et maison à feuille, comme
/// sur la maquette. L'API ne livre pas encore de photos.
class const ListingPlaceholder({
  super.key,
  final double radius = 0,
  final double iconFactor = .46,
  final double maxIcon = 56,
  final bool plain = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          color: plain ? HomeColors.card : null,
          gradient: plain
              ? null
              : LinearGradient(
                  begin: const Alignment(-.34, -1),
                  end: const Alignment(.34, 1),
                  colors: [HomeColors.thumbTop, HomeColors.thumbBottom],
                ),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final size = (box.maxWidth * iconFactor).clamp(0.0, maxIcon);
            return Center(
              child: SizedBox.square(
                dimension: size,
                child: const CustomPaint(painter: _HouseLeafPainter()),
              ),
            );
          },
        ),
      ),
    );
  }
}

class const _HouseLeafPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    final paint = Paint()
      ..color = HomeColors.accent.withValues(alpha: .75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roof = Path()
      ..moveTo(3, 10.5)
      ..lineTo(12, 3)
      ..lineTo(21, 10.5);
    final wall = Path()
      ..moveTo(5, 9.2)
      ..lineTo(5, 20)
      ..lineTo(10.4, 20);
    final chimney = Path()
      ..moveTo(19, 9.2)
      ..relativeLineTo(0, 2.6);
    final leaf = Path()
      ..moveTo(12.4, 20.6)
      ..relativeCubicTo(0, -4, 2.5, -6.4, 7.2, -6.4)
      ..relativeCubicTo(0, 4.5, -2.5, 6.4, -7.2, 6.4)
      ..close();
    final vein = Path()
      ..moveTo(12.4, 20.6)
      ..relativeCubicTo(1.2, -1.9, 2.5, -3, 4.2, -3.9);
    for (final path in [roof, wall, chimney, leaf, vein]) {
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_HouseLeafPainter oldDelegate) => false;
}
