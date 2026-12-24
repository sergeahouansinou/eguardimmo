import 'package:flutter/material.dart';

/// Bandeau illustré de la fiche d'agence (124 px) : l'illustration de la
/// maquette, recadrée en « slice » comme son SVG.
class const AgencyBanner({super.key}) extends StatelessWidget {
  static const height = 124.0;

  @override
  Widget build(BuildContext context) {
    return const ExcludeSemantics(
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _BannerPainter()),
      ),
    );
  }
}

class const _BannerPainter() extends CustomPainter {
  static const _minX = -30.0;
  static const _width = 116.0;
  static const _height = 56.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _width > size.height / _height
        ? size.width / _width
        : size.height / _height;
    canvas
      ..clipRect(Offset.zero & size)
      ..translate(
        (size.width - _width * scale) / 2,
        (size.height - _height * scale) / 2,
      )
      ..scale(scale)
      ..translate(-_minX, 0);
    Paint fill(int color, [double opacity = 1]) =>
        Paint()..color = Color(color).withValues(alpha: opacity);
    canvas
      ..drawRect(const Rect.fromLTWH(-40, 0, 140, 56), fill(0xFFEDF5F7))
      ..drawCircle(const Offset(46, 11), 5, fill(0xFFFFFFFF, .75));
    final far = Path()
      ..moveTo(-40, 40)
      ..quadraticBezierTo(-10, 24, 22, 38)
      ..quadraticBezierTo(54, 52, 100, 34)
      ..lineTo(100, 56)
      ..lineTo(-40, 56)
      ..close();
    final near = Path()
      ..moveTo(-40, 46)
      ..quadraticBezierTo(0, 36, 34, 46)
      ..quadraticBezierTo(68, 56, 100, 44)
      ..lineTo(100, 56)
      ..lineTo(-40, 56)
      ..close();
    final roof = Path()
      ..moveTo(6, 32)
      ..lineTo(28, 15)
      ..lineTo(50, 32)
      ..close();
    canvas
      ..drawPath(far, fill(0xFFBFD8DF))
      ..drawPath(near, fill(0xFF7FB8C7))
      ..drawPath(roof, fill(0xFF1A6F84))
      ..drawRect(const Rect.fromLTWH(9, 32, 38, 16), fill(0xFFFFFFFF))
      ..drawRect(const Rect.fromLTWH(38, 17, 5, 9), fill(0xFF2F4A6D))
      ..drawRect(const Rect.fromLTWH(13, 36, 7, 6), fill(0xFFDCE9ED))
      ..drawRect(const Rect.fromLTWH(36, 36, 7, 6), fill(0xFF5B8DB8))
      ..drawRect(const Rect.fromLTWH(24, 38, 8, 10), fill(0xFF0B2E38))
      ..drawRect(const Rect.fromLTWH(-40, 50, 140, 6), fill(0xFF1A6F84))
      ..drawLine(
        const Offset(50, 40),
        const Offset(50, 52),
        Paint()
          ..color = const Color(0xFF5A6B7B)
          ..strokeWidth = 1.5,
      )
      ..drawRect(const Rect.fromLTWH(44, 33, 11, 8), fill(0xFF1A6F84))
      ..drawRect(const Rect.fromLTWH(46, 35, 7, 1.5), fill(0xFFFFFFFF))
      ..drawRect(const Rect.fromLTWH(46, 38, 5, 1.5), fill(0xFFFFFFFF));
  }

  @override
  bool shouldRepaint(_BannerPainter oldDelegate) => false;
}
