import 'dart:math' as math;
import 'dart:ui';

Path parseSvgPath(String data) {
  final path = Path();
  final tokens = RegExp(
    r'([MmLlHhVvCcSsQqTtAaZz])|(-?(?:\d+\.?\d*|\.\d+)(?:e[-+]?\d+)?)',
  ).allMatches(data).map((m) => m.group(0)!).toList();
  var i = 0;
  var cx = 0.0, cy = 0.0, sx = 0.0, sy = 0.0;
  var lastCtrl = Offset.zero;
  var hasCtrl = false;
  String? cmd;
  double next() => double.parse(tokens[i++]);
  bool isNumber() =>
      i < tokens.length && !RegExp(r'^[A-Za-z]$').hasMatch(tokens[i]);
  while (i < tokens.length) {
    if (RegExp(r'^[A-Za-z]$').hasMatch(tokens[i])) cmd = tokens[i++];
    final c = cmd!;
    final rel = c == c.toLowerCase();
    switch (c.toUpperCase()) {
      case 'Z':
        path.close();
        cx = sx;
        cy = sy;
        hasCtrl = false;
      case 'M':
        var x = next(), y = next();
        if (rel) {
          x += cx;
          y += cy;
        }
        path.moveTo(x, y);
        cx = sx = x;
        cy = sy = y;
        hasCtrl = false;
        cmd = rel ? 'l' : 'L';
      case 'L':
        while (isNumber()) {
          var x = next(), y = next();
          if (rel) {
            x += cx;
            y += cy;
          }
          path.lineTo(x, y);
          cx = x;
          cy = y;
        }
        hasCtrl = false;
      case 'H':
        while (isNumber()) {
          final x = next() + (rel ? cx : 0);
          path.lineTo(x, cy);
          cx = x;
        }
        hasCtrl = false;
      case 'V':
        while (isNumber()) {
          final y = next() + (rel ? cy : 0);
          path.lineTo(cx, y);
          cy = y;
        }
        hasCtrl = false;
      case 'C':
        while (isNumber()) {
          final o = rel ? Offset(cx, cy) : Offset.zero;
          final a = Offset(next(), next()) + o;
          final b = Offset(next(), next()) + o;
          final e = Offset(next(), next()) + o;
          path.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
          lastCtrl = b;
          hasCtrl = true;
          cx = e.dx;
          cy = e.dy;
        }
      case 'S':
        while (isNumber()) {
          final o = rel ? Offset(cx, cy) : Offset.zero;
          final a = hasCtrl
              ? Offset(2 * cx - lastCtrl.dx, 2 * cy - lastCtrl.dy)
              : Offset(cx, cy);
          final b = Offset(next(), next()) + o;
          final e = Offset(next(), next()) + o;
          path.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
          lastCtrl = b;
          hasCtrl = true;
          cx = e.dx;
          cy = e.dy;
        }
      case 'Q':
        while (isNumber()) {
          final o = rel ? Offset(cx, cy) : Offset.zero;
          final a = Offset(next(), next()) + o;
          final e = Offset(next(), next()) + o;
          path.quadraticBezierTo(a.dx, a.dy, e.dx, e.dy);
          lastCtrl = a;
          hasCtrl = true;
          cx = e.dx;
          cy = e.dy;
        }
      case 'T':
        while (isNumber()) {
          final o = rel ? Offset(cx, cy) : Offset.zero;
          final a = hasCtrl
              ? Offset(2 * cx - lastCtrl.dx, 2 * cy - lastCtrl.dy)
              : Offset(cx, cy);
          final e = Offset(next(), next()) + o;
          path.quadraticBezierTo(a.dx, a.dy, e.dx, e.dy);
          lastCtrl = a;
          hasCtrl = true;
          cx = e.dx;
          cy = e.dy;
        }
      case 'A':
        while (isNumber()) {
          final rx = next(), ry = next(), rot = next();
          final large = next() != 0, sweep = next() != 0;
          var x = next(), y = next();
          if (rel) {
            x += cx;
            y += cy;
          }
          path.arcToPoint(
            Offset(x, y),
            radius: Radius.elliptical(rx.abs(), ry.abs()),
            rotation: rot * math.pi / 180,
            largeArc: large,
            clockwise: sweep,
          );
          cx = x;
          cy = y;
        }
        hasCtrl = false;
    }
  }
  return path;
}
