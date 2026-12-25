import 'package:flutter/material.dart';

import 'planche_style.dart';

/// Vignette (`.thumb`) : dégradé bleu pâle et, sans photo, la maison à feuille
/// de la maquette. [child] remplace le dessin (image réelle).
class const PlancheThumb({
  super.key,
  final double size = 44,
  final Widget? child,
  final double radius = 10,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: const Alignment(-.34, -1),
                end: const Alignment(.34, 1),
                colors: [PlancheColors.thumbTop, PlancheColors.thumbBottom],
              ),
            ),
            child:
                child ??
                Center(
                  child: SizedBox.square(
                    dimension: size * .46,
                    child: const CustomPaint(painter: _HousePainter()),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

class const _HousePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 24;
    canvas.scale(k);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = PlancheColors.accent.withValues(alpha: .75);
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
          ..cubicTo(12.4, 16.6, 14.9, 14.2, 19.6, 14.2)
          ..cubicTo(19.6, 18.7, 17.1, 20.6, 12.4, 20.6)
          ..close(),
        paint,
      )
      ..drawPath(
        Path()
          ..moveTo(12.4, 20.6)
          ..cubicTo(13.6, 18.7, 14.9, 17.6, 16.6, 16.7),
        paint,
      );
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}

/// Pastille de personne (`.av`) : initiales sur fond blanc cerclé de bleu.
class const PlancheAvatar({
  super.key,
  required final String initials,
  final bool small = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = small ? 32.0 : 44.0;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: PlancheColors.card,
          shape: BoxShape.circle,
          border: Border.all(color: PlancheColors.ringBorder, width: 1.5),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            initials,
            style: TextStyle(
              fontSize: small ? 12 : 15,
              fontWeight: FontWeight.w600,
              color: PlancheColors.accentDark,
            ),
          ),
        ),
      ),
    );
  }
}
