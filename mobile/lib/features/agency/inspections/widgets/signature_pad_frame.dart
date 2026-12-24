import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import 'signature_pad.dart';

/// Zone de signature de la planche 110 (`.pad`) : cadre blanc de 260 px,
/// ligne de signature en pointillés, croix et invite tant que rien n'est
/// tracé. Le tracé lui-même est celui du pavé réel.
class const SignaturePadFrame({
  super.key,
  required final SignaturePadController controller,
}) extends StatelessWidget {
  static const height = 260.0;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: PlancheColors.white,
      borderRadius: BorderRadius.circular(PlancheLayout.radius),
      border: Border.all(color: PlancheColors.border),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Positioned(
          left: 20,
          right: 20,
          bottom: 46,
          child: ExcludeSemantics(child: _Baseline()),
        ),
        const Positioned(
          left: 20,
          bottom: 52,
          child: ExcludeSemantics(
            child: Text(
              '×',
              style: TextStyle(fontSize: 18, color: PlancheColors.chevron),
            ),
          ),
        ),
        SignaturePad(controller: controller, height: height - 2),
        Positioned.fill(
          child: IgnorePointer(
            child: ListenableBuilder(
              listenable: controller,
              builder: (_, _) => controller.hasDrawn
                  ? const SizedBox.shrink()
                  : const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: [
                            Icon(
                              PlancheIcons.signature,
                              size: 18,
                              color: PlancheColors.placeholder,
                            ),
                            Flexible(
                              child: Text(
                                'Touchez ici pour signer',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: PlancheColors.placeholder,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ],
    ),
  );
}

class const _Baseline() extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(height: 1, child: CustomPaint(painter: _DashPainter()));
}

class const _DashPainter() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = PlancheColors.chevron
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, 0),
        Offset((x + 3).clamp(0, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter oldDelegate) => false;
}
