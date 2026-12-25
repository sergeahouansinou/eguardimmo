import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_style.dart';

enum PlaceMapStyle() {
  plan,
  hybrid;

  Color get ground => switch (this) {
    plan => EgBrightness.pick(const Color(0xFFE6EDEF), const Color(0xFF1F1F1F)),
    hybrid => Color(0xFF3F5660),
  };

  Color get grid => switch (this) {
    plan => EgBrightness.pick(const Color(0xFFCFDBDE), const Color(0xFF2A2A2A)),
    hybrid => Color(0xFF4A6068),
  };

  Color get road => switch (this) {
    plan => EgBrightness.pick(const Color(0xFFFFFFFF), const Color(0xFF3A3A3A)),
    hybrid => Color(0xFF8E9A92),
  };

  Color? get roadEdge => switch (this) {
    plan => EgBrightness.pick(const Color(0xFFD0DCD4), const Color(0xFF3A3A3A)),
    hybrid => null,
  };

  Color get park => switch (this) {
    plan => EgBrightness.pick(const Color(0xFFD4E3E6), const Color(0xFF1E2A2C)),
    hybrid => Color(0xFF2F4650),
  };

  Color get water => switch (this) {
    plan => EgBrightness.pick(const Color(0xFFB9D8EE), const Color(0xFF16303F)),
    hybrid => Color(0xFF2D5B7A),
  };

  Color get label => switch (this) {
    plan => EgBrightness.pick(const Color(0xFF5F7176), EgTokens.darkTextSubtle),
    hybrid => EgBrightness.pick(
      const Color(0xFFE8EEEF),
      EgTokens.darkBorderDefault,
    ),
  };
}

enum _ShapeKind() {
  road,
  park,
  water,
}

class const _Shape(
  final _ShapeKind kind, {
  final double left = 0,
  final double right = 0,
  final double top = 0,
  final double bottom = 0,
  final double? width,
  final double? height,
  final double? widthPx,
  final double? heightPx,
  final double degrees = 0,
}) {
  Rect rect(Size size) {
    final w = widthPx ?? (width ?? 1 - left - right) * size.width;
    final h = heightPx ?? (height ?? 1 - top - bottom) * size.height;
    return Rect.fromLTWH(left * size.width, top * size.height, w, h);
  }
}

enum PlaceMapLayout(final List<_Shape> _shapes) {
  detail([
    _Shape(
      _ShapeKind.road,
      left: -.05,
      right: -.05,
      top: .36,
      heightPx: 14,
      degrees: -5,
    ),
    _Shape(
      _ShapeKind.road,
      top: -.05,
      bottom: -.05,
      left: .62,
      widthPx: 12,
      degrees: 4,
    ),
    _Shape(
      _ShapeKind.road,
      left: -.10,
      width: 1.3,
      top: .8,
      heightPx: 9,
      degrees: 10,
    ),
    _Shape(_ShapeKind.park, left: .06, top: .56, width: .32, height: .22),
    _Shape(_ShapeKind.park, left: .72, top: .10, width: .22, height: .20),
    _Shape(_ShapeKind.water, left: .68, top: .84, width: .60, height: .50),
  ]),
  thumb([
    _Shape(
      _ShapeKind.road,
      left: -.05,
      right: -.05,
      top: .40,
      heightPx: 14,
      degrees: -5,
    ),
    _Shape(
      _ShapeKind.road,
      top: -.05,
      bottom: -.05,
      left: .62,
      widthPx: 12,
      degrees: 4,
    ),
    _Shape(_ShapeKind.park, left: .08, top: .60, width: .30, height: .30),
  ]),
  picker([
    _Shape(
      _ShapeKind.road,
      left: -.05,
      right: -.05,
      top: .30,
      heightPx: 16,
      degrees: -5,
    ),
    _Shape(
      _ShapeKind.road,
      top: -.05,
      bottom: -.05,
      left: .64,
      widthPx: 14,
      degrees: 3,
    ),
    _Shape(
      _ShapeKind.road,
      top: -.05,
      bottom: -.05,
      left: .20,
      widthPx: 10,
      degrees: -2,
    ),
    _Shape(
      _ShapeKind.road,
      left: -.10,
      width: 1.3,
      top: .68,
      heightPx: 10,
      degrees: 9,
    ),
    _Shape(_ShapeKind.park, left: .26, top: .44, width: .30, height: .16),
    _Shape(_ShapeKind.park, left: .72, top: .08, width: .22, height: .14),
    _Shape(_ShapeKind.water, left: .66, top: .78, width: .70, height: .40),
  ]),
}

class const PlaceMapLabel({
  required final String text,
  required final Offset at,
  final double degrees = 0,
}) {}

class const PlaceMapCanvas({
  super.key,
  required final PlaceMapLayout layout,
  final PlaceMapStyle style = PlaceMapStyle.plan,
  final Offset? pin,
  final String? tip,
  final List<PlaceMapLabel> labels = const [],
  final ValueChanged<Offset>? onPick,
  final String semanticLabel = 'Carte',
  final List<Widget> overlays = const [],
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final size = Size(box.maxWidth, box.maxHeight);
      final point = pin;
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
                CustomPaint(painter: _PlaceMapPainter(layout, style)),
                for (final label in labels)
                  Positioned(
                    left: label.at.dx * size.width,
                    top: label.at.dy * size.height,
                    child: Transform.rotate(
                      angle: label.degrees * math.pi / 180,
                      child: Text(
                        label.text,
                        maxLines: 1,
                        softWrap: false,
                        style: AgText.of(
                          11,
                          14,
                          weight: FontWeight.w500,
                          color: style.label,
                        ),
                      ),
                    ),
                  ),
                if (point != null)
                  Positioned(
                    left: point.dx * size.width,
                    top: point.dy * size.height,
                    child: FractionalTranslation(
                      translation: const Offset(-.5, -1),
                      child: PlacePin(tip: tip),
                    ),
                  ),
                ...overlays,
              ],
            ),
          ),
        ),
      );
    },
  );
}

class const PlacePin({super.key, final String? tip}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 2,
    children: [
      if (tip case final text?)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: AgText.of(
              11,
              14,
              weight: FontWeight.w600,
              color: AgColors.text,
            ),
          ),
        ),
      Icon(
        AgIcons.pin,
        size: 40,
        color: AgColors.error,
        shadows: const [
          Shadow(color: Color(0x5914202A), offset: Offset(0, 2), blurRadius: 2),
        ],
      ),
    ],
  );
}

class _PlaceMapPainter(final PlaceMapLayout layout, final PlaceMapStyle style)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = style.ground);
    final grid = Paint()
      ..color = style.grid
      ..strokeWidth = 1;
    for (var x = 0.5; x < size.width; x += 26) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = 0.5; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    for (final shape in layout._shapes) {
      final rect = shape.rect(size);
      canvas
        ..save()
        ..translate(rect.center.dx, rect.center.dy)
        ..rotate(shape.degrees * math.pi / 180);
      final local = Rect.fromCenter(
        center: Offset.zero,
        width: rect.width,
        height: rect.height,
      );
      switch (shape.kind) {
        case _ShapeKind.road:
          final edge = style.roadEdge;
          if (edge != null) {
            canvas.drawRect(local.inflate(1), Paint()..color = edge);
          }
          canvas.drawRect(local, Paint()..color = style.road);
        case _ShapeKind.park:
          canvas.drawRRect(
            RRect.fromRectAndRadius(local, const Radius.circular(10)),
            Paint()..color = style.park,
          );
        case _ShapeKind.water:
          canvas.drawOval(local, Paint()..color = style.water);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PlaceMapPainter old) =>
      old.layout != layout || old.style != style;
}
