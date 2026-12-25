import 'package:flutter/material.dart';

import '../../../../../core/media/org_logo.dart';
import '../../../../../core/theme/brightness.dart';
import '../../../../../core/theme/tokens.dart';
import '../../../org_ui/ag_style.dart';

/// Vignette d'une agence (`.thumb`) : son logo, sinon la maison de la planche
/// sur un dégradé clair.
class const AgencyThumb({
  super.key,
  required final String name,
  required final String organization,
  required final String? logoVersion,
  final double size = 56,
  final double radius = 10,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (logoVersion != null) {
      return OrgLogo(
        name: name,
        organization: organization,
        logoVersion: logoVersion,
        size: size,
      );
    }
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: const Alignment(-.34, -.94),
            end: const Alignment(.34, .94),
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
        child: CustomPaint(
          size: Size.square(size * .46),
          painter: const _HousePainter(),
        ),
      ),
    );
  }
}

class const _HousePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * u
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AgC.accent.withValues(alpha: .75);
    Path line(List<(double, double)> points) {
      final path = Path()..moveTo(points.first.$1 * u, points.first.$2 * u);
      for (final (x, y) in points.skip(1)) {
        path.lineTo(x * u, y * u);
      }
      return path;
    }

    final leaf = Path()
      ..moveTo(12.4 * u, 20.6 * u)
      ..cubicTo(12.4 * u, 16.6 * u, 14.9 * u, 14.2 * u, 19.6 * u, 14.2 * u)
      ..cubicTo(19.6 * u, 18.7 * u, 17.1 * u, 20.6 * u, 12.4 * u, 20.6 * u)
      ..close();
    final stem = Path()
      ..moveTo(12.4 * u, 20.6 * u)
      ..cubicTo(13.6 * u, 18.7 * u, 14.9 * u, 17.6 * u, 16.6 * u, 16.7 * u);
    for (final path in [
      line(const [(3, 10.5), (12, 3), (21, 10.5)]),
      line(const [(5, 9.2), (5, 20), (10.4, 20)]),
      line(const [(19, 9.2), (19, 11.8)]),
      leaf,
      stem,
    ]) {
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}
