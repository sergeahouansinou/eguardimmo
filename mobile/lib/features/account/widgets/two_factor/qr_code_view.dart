import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../utils/qr_matrix.dart';

/// QR code `.qr` : 168 px dans un cadre blanc de 8 px, filet et rayon 12. Le
/// motif est calculé sur l'appareil ; deux modules de marge blanche autour
/// gardent le code lisible par les applications d'authentification.
class const QrCodeView({super.key, required final String data})
    extends StatelessWidget {
  static const side = 168.0;

  @override
  Widget build(BuildContext context) {
    final matrix = QrMatrix.encode(data);
    return Semantics(
      container: true,
      image: true,
      label: 'QR code de configuration',
      excludeSemantics: true,
      child: Container(
        width: side + 16 + 2,
        height: side + 16 + 2,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFDDE4E5)),
        ),
        child: matrix == null
            ? const SizedBox.shrink()
            : CustomPaint(painter: _QrPainter(matrix)),
      ),
    );
  }
}

class _QrPainter(final List<List<bool>> _matrix) extends CustomPainter {
  static const _margin = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final count = _matrix.length + 2 * _margin;
    final module = size.width / count;
    final paint = Paint()..color = PlancheColors.text;
    for (var row = 0; row < _matrix.length; row++) {
      for (var column = 0; column < _matrix.length; column++) {
        if (!_matrix[row][column]) continue;
        canvas.drawRect(
          Rect.fromLTWH(
            (column + _margin) * module,
            (row + _margin) * module,
            module + 0.4,
            module + 0.4,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) =>
      !identical(oldDelegate._matrix, _matrix);
}
