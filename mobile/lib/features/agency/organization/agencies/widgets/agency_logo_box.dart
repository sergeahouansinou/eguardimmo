import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../org_ui/ag_style.dart';

const _camera = IconData(0xf3f6, fontFamily: 'AuthIcons');

/// Zone du logo de la planche 163 : cadre en pointillés de 96 px, appareil
/// photo et « Logo » tant qu'aucune image n'est choisie.
class const AgencyLogoBox({
  super.key,
  required final Uint8List? bytes,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: bytes == null ? 'Ajouter un logo' : 'Changer le logo',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: CustomPaint(
          painter: const _DashedFrame(),
          child: SizedBox.square(
            dimension: 96,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: bytes == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: 4,
                      children: [
                        Icon(_camera, size: 26, color: AgC.muted),
                        Text(
                          'Logo',
                          style: TextStyle(fontSize: 12, color: AgC.muted),
                        ),
                      ],
                    )
                  : Image.memory(
                      bytes!,
                      fit: BoxFit.cover,
                      semanticLabel: 'Logo choisi',
                      errorBuilder: (_, _, _) =>
                          const Icon(_camera, size: 26, color: AgC.muted),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _DashedFrame() extends CustomPainter {
  static const _dash = 5.0;
  static const _gap = 4.0;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(12),
    ).deflate(.75);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AgC.box;
    for (final metric in (Path()..addRRect(frame)).computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash + _gap) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedFrame oldDelegate) => false;
}
