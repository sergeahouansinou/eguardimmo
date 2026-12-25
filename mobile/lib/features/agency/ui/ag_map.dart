import 'package:flutter/material.dart';

import '../../../core/theme/brightness.dart';
import 'ag_icons.dart';
import 'ag_style.dart';

/// Fond de carte schématique : quadrillage, rues, parcs, plan d'eau.
class const AgMapCanvas({
  super.key,
  final Offset? pin,
  final ValueChanged<Offset>? onPick,
  final List<AgMapLabel> labels = const [],
  final String semanticLabel = 'Carte : touchez pour placer le repère',
  final Widget? overlay,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      return Semantics(
        label: semanticLabel,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: onPick == null
              ? null
              : (details) => onPick!(
                  Offset(
                    details.localPosition.dx / size.width,
                    details.localPosition.dy / size.height,
                  ),
                ),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(painter: const _MapPainter()),
                for (final label in labels)
                  Positioned(
                    left: label.at.dx * size.width,
                    top: label.at.dy * size.height,
                    child: Text(
                      label.text,
                      style: AgText.of(
                        11,
                        14,
                        weight: FontWeight.w500,
                        color: AgColors.muted,
                      ),
                    ),
                  ),
                if (pin case final point?)
                  Positioned(
                    left: point.dx * size.width - 21,
                    top: point.dy * size.height - 42,
                    child: IgnorePointer(
                      child: Icon(AgIcons.pin, size: 42, color: AgColors.error),
                    ),
                  ),
                ?overlay,
              ],
            ),
          ),
        ),
      );
    },
  );
}

class const AgMapLabel({required final String text, required final Offset at});

class const _MapPainter() extends CustomPainter {
  static Color get _ground =>
      EgBrightness.pick(const Color(0xFFE6EDEF), const Color(0xFF1F1F1F));
  static Color get _grid =>
      EgBrightness.pick(const Color(0xFFCFDBDE), const Color(0xFF2A2A2A));
  static Color get _park =>
      EgBrightness.pick(const Color(0xFFD4E3E6), const Color(0xFF1E2A2C));
  static Color get _water =>
      EgBrightness.pick(const Color(0xFFB9D8EE), const Color(0xFF16303F));
  static Color get _roadEdge =>
      EgBrightness.pick(const Color(0xFFD0DCD4), const Color(0xFF3A3A3A));

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _ground);
    final gridPaint = Paint()
      ..color = _grid
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 0.0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final w = size.width;
    final h = size.height;
    canvas.drawOval(
      Rect.fromLTWH(w * 0.66, h * 0.8, w * 0.7, h * 0.4),
      Paint()..color = _water,
    );
    final park = Paint()..color = _park;
    for (final rect in [
      Rect.fromLTWH(w * 0.26, h * 0.48, w * 0.3, h * 0.16),
      Rect.fromLTWH(w * 0.72, h * 0.11, w * 0.22, h * 0.14),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(10)),
        park,
      );
    }
    final road = Paint()
      ..color = EgBrightness.pick(
        const Color(0xFFFFFFFF),
        const Color(0xFF3A3A3A),
      );
    final edge = Paint()
      ..color = _roadEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final rect in [
      Rect.fromLTWH(-20, h * 0.33, w + 40, 53),
      Rect.fromLTWH(w * 0.43, -10, 70, h + 20),
      Rect.fromLTWH(w * 0.06, -10, 40, h + 20),
      Rect.fromLTWH(-30, h * 0.7, w + 60, 60),
    ]) {
      canvas.drawRect(rect, road);
      canvas.drawRect(rect, edge);
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) => false;
}

/// Pastille de la carte (« Piquer sur la carte », « Plan »).
class const AgMapPill({
  super.key,
  required final String label,
  final IconData? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: EgBrightness.pick(
        const Color(0xF0FFFFFF),
        const Color(0xF01F1F1F),
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AgColors.control),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          if (icon != null) Icon(icon, size: 14, color: AgColors.accentDark),
          Text(
            label,
            style: AgText.of(
              12,
              18,
              weight: FontWeight.w600,
              color: AgColors.accentDark,
            ),
          ),
        ],
      ),
    ),
  );
}
