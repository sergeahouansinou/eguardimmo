import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../capture/capture_models.dart';
import '../capture/pdf_image.dart';

/// Porte les tracés, l'état « a signé » et l'export : l'écran parent pilote
/// le pavé (effacer, valider) sans dépendre de son état interne.
class SignaturePadController() extends ChangeNotifier {
  static const exportPixelRatio = 2.0;

  final GlobalKey _boundaryKey = GlobalKey();
  final List<List<Offset>> _strokes = [];
  bool _drawing = false;

  /// Vrai pendant qu'un doigt trace : l'écran parent gèle son défilement,
  /// sinon un trait vertical ferait défiler la page au lieu de signer.
  bool get isDrawing => _drawing;

  List<List<Offset>> get strokes => List.unmodifiable(_strokes);

  bool get hasDrawn => _strokes.isNotEmpty;

  void clear() {
    _strokes.clear();
    notifyListeners();
  }

  void _start(Offset point) {
    _drawing = true;
    _strokes.add([point]);
    notifyListeners();
  }

  void _end() {
    if (!_drawing) return;
    _drawing = false;
    notifyListeners();
  }

  void _extend(Offset point) {
    if (_strokes.isEmpty) return;
    _strokes.last.add(point);
    notifyListeners();
  }

  /// PNG (fond blanc, encre sombre) et pixels pour le PDF ; null si rien
  /// n'est tracé ou si le pavé n'est pas affiché.
  Future<SignatureImage?> export() async {
    if (!hasDrawn) return null;
    final boundary =
        _boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: exportPixelRatio);
    try {
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (png == null || rgba == null) return null;
      return SignatureImage(
        png: png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
        pdf: PdfImage.rgba(
          rgba: Uint8List.sublistView(rgba),
          width: image.width,
          height: image.height,
        ),
      );
    } finally {
      image.dispose();
    }
  }
}

/// Zone de signature au doigt ou au stylet, exportable par
/// [SignaturePadController.export].
class const SignaturePad({
  super.key,
  required final SignaturePadController controller,
  final double height = 180,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Zone de signature manuscrite',
    child: SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: RepaintBoundary(
          key: controller._boundaryKey,
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) => controller._start(event.localPosition),
            onPointerMove: (event) => controller._extend(event.localPosition),
            onPointerUp: (_) => controller._end(),
            onPointerCancel: (_) => controller._end(),
            child: ListenableBuilder(
              listenable: controller,
              builder: (_, _) => CustomPaint(
                painter: SignaturePainter(controller.strokes),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Fond blanc et encre fixes, quel que soit le thème : le tracé est imprimé
/// dans un PDF sur fond blanc.
class SignaturePainter(final List<List<Offset>> strokes) extends CustomPainter {
  static const ink = Color(0xFF0C1015);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final line = Paint()
      ..color = ink
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    for (final stroke in strokes) {
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, 1.25, Paint()..color = ink);
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        final from = stroke[i - 1];
        final to = stroke[i];
        path.quadraticBezierTo(
          from.dx,
          from.dy,
          (from.dx + to.dx) / 2,
          (from.dy + to.dy) / 2,
        );
      }
      path.lineTo(stroke.last.dx, stroke.last.dy);
      canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(SignaturePainter oldDelegate) => true;
}
