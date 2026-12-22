import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';
import '../../utils/qr_matrix.dart';

/// QR code `.qr` : 168 px dans un cadre blanc de 8 px, filet et rayon 12. Le
/// motif est calculé sur l'appareil ; deux modules de marge blanche autour
/// gardent le code lisible par les applications d'authentification.
class const QrCodeView({super.key, required final String data})
    extends StatelessWidget {
  static const side = 168.0;

  static const tooLong =
      'Ce QR code est trop long pour être affiché : saisissez la clé de configuration à la main dans votre application.';

  @override
  Widget build(BuildContext context) {
    final matrix = QrMatrix.encode(data);
    final frame = BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: const Color(0xFFDDE4E5)),
    );
    if (matrix == null) {
      return Container(
        width: side + 16 + 2,
        constraints: const BoxConstraints(minHeight: side + 16 + 2),
        padding: const EdgeInsets.all(12),
        alignment: Alignment.center,
        decoration: frame,
        child: const Text(
          tooLong,
          textAlign: TextAlign.center,
          style: PlancheText.t2,
        ),
      );
    }
    return Semantics(
      container: true,
      image: true,
      label: 'QR code de configuration',
      excludeSemantics: true,
      child: Container(
        width: side + 16 + 2,
        height: side + 16 + 2,
        padding: const EdgeInsets.all(8),
        decoration: frame,
        child: CustomPaint(painter: _QrPainter(matrix)),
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
