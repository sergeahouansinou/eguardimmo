import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../ui/ag_style.dart';

class const DashTileData({
  required final String label,
  required final String value,
  required final String detail,
  required final VoidCallback onTap,
  Color? valueColor,
  Color? detailColor,
  final double? ring,
}) {
  final Color? _valueColor = valueColor;
  Color get valueColor => _valueColor ?? AgColors.text;

  final Color? _detailColor = detailColor;
  Color get detailColor => _detailColor ?? AgColors.muted;
}

/// Quatre indicateurs en grille 2 × 2, séparés par un filet de 1 px.
class const DashTiles({super.key, required final List<DashTileData> tiles})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AgColors.hairline,
      borderRadius: BorderRadius.circular(AgLayout.radius),
      border: Border.all(color: AgColors.control),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AgLayout.radius - 1),
      child: Column(
        spacing: 1,
        children: [
          for (var row = 0; row < tiles.length; row += 2)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 1,
                children: [
                  for (var col = row; col < row + 2; col++)
                    Expanded(
                      child: col < tiles.length
                          ? _Tile(data: tiles[col])
                          : ColoredBox(color: AgColors.card),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class const _Tile({required final DashTileData data}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '${data.label} : ${data.value}, ${data.detail}',
    excludeSemantics: true,
    child: Material(
      color: AgColors.card,
      child: InkWell(
        onTap: data.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.label,
                      style: AgText.of(
                        12,
                        16,
                        weight: FontWeight.w500,
                        color: AgColors.muted,
                      ),
                    ),
                    Text(
                      data.value,
                      style: AgText.of(
                        18,
                        28,
                        weight: FontWeight.w600,
                        color: data.valueColor,
                      ),
                    ),
                    Text(
                      data.detail,
                      style: AgText.of(
                        12,
                        16,
                        weight: FontWeight.w500,
                        color: data.detailColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (data.ring case final ratio?)
                SizedBox.square(
                  dimension: 36,
                  child: CustomPaint(painter: _RingPainter(ratio)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class const _RingPainter(final double ratio) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(rect, 0, math.pi * 2, false, paint..color = AgColors.hairline)
      ..drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * ratio.clamp(0, 1),
        false,
        paint..color = AgColors.accent,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.ratio != ratio;
}
