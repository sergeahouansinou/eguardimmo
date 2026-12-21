import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

class const TabIconRasterException({required final IconData icon})
    implements Exception {
  @override
  String toString() =>
      'Icône ${icon.codePoint.toRadixString(16)} non convertie en PNG';
}

/// Dessine un glyphe d'une police d'icônes en PNG noir, pour la barre native
/// iOS qui le recolore.
abstract final class TabIconRaster() {
  static const Color _ink = Color(0xFF000000);

  static Future<Uint8List> png(
    IconData icon, {
    required double size,
    required double scale,
  }) async {
    final side = (size * scale).round();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: side.toDouble(),
          height: 1,
          color: _ink,
        ),
      ),
    )..layout();
    painter.paint(
      canvas,
      Offset((side - painter.width) / 2, (side - painter.height) / 2),
    );
    painter.dispose();

    final image = await recorder.endRecording().toImage(side, side);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw TabIconRasterException(icon: icon);
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}
