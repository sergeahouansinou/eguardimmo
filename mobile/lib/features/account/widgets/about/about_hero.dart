import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/widgets/planche/planche.dart';

/// Bandeau `.hero` de la maquette 41 : trois vignettes à pictogramme et logo
/// de 68 px à cheval sur le bord bas. Il déborde de 10 px de chaque côté
/// (marge négative des planches).
class const AboutHero({super.key}) extends StatelessWidget {
  static const height = 150.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -PlancheLayout.screenInset,
            right: -PlancheLayout.screenInset,
            top: 0,
            bottom: 0,
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (var index = 0; index < 3; index++)
                    const Expanded(child: _Tile()),
                ],
              ),
            ),
          ),
          const Positioned(bottom: -34, left: 0, right: 0, child: _Logo()),
        ],
      ),
    );
  }
}

class const _Tile() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-.35, -1),
          end: const Alignment(.35, 1),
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
      child: Center(
        child: LayoutBuilder(
          builder: (context, box) {
            final side = (box.maxWidth * .44).clamp(0.0, 56.0);
            return SizedBox.square(
              dimension: side,
              child: const CustomPaint(painter: _HousePainter()),
            );
          },
        ),
      ),
    );
  }
}

class const _HousePainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.scale(scale);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.4
      ..color = const Color(0xBF1A6F84);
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
      ..lineTo(19, 11.8);
    final leaf = Path()
      ..moveTo(12.4, 20.6)
      ..cubicTo(12.4, 16.6, 14.9, 14.2, 19.6, 14.2)
      ..cubicTo(19.6, 18.7, 17.1, 20.6, 12.4, 20.6)
      ..close();
    final vein = Path()
      ..moveTo(12.4, 20.6)
      ..cubicTo(13.6, 18.7, 14.9, 17.6, 16.6, 16.7);
    for (final path in [roof, wall, chimney, leaf, vein]) {
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(_HousePainter oldDelegate) => false;
}

class const _Logo() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 68,
        height: 68,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: PlancheColors.accentFill,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: PlancheColors.background, width: 4),
          boxShadow: const [
            BoxShadow(
              color: Color(0x40059669),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: const ExcludeSemantics(
          child: Icon(
            PlancheIcons.building2Fill,
            size: 34,
            color: PlancheColors.onAccent,
          ),
        ),
      ),
    );
  }
}
