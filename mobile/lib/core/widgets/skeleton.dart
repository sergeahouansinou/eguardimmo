import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import 'ruled.dart';

/// Forme du contenu attendu : le squelette en dessine la silhouette.
enum SkeletonKind() {
  list,
  detail,
  thread,
  document,
  photo,
  compact,
}

typedef SkeletonColors = ({
  Color base,
  Color highlight,
  Color frame,
  Color soft,
  Color onSoft,
});

/// Chargement dessiné en vecteurs animés (équivalent d'un SVG animé) : la
/// silhouette du contenu attendu, balayée par un reflet. Mouvement coupé
/// quand le système demande de réduire les animations.
class const Skeleton({
  super.key,
  final SkeletonKind kind = SkeletonKind.list,
  final String label = 'Chargement en cours',
  final String? caption,
  final int rows = 5,
  final bool bare = false,
}) extends StatefulWidget {
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState()
    extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 0.75;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = Color.lerp(p.surfaceMuted, p.border, 0.6)!;
    final SkeletonColors colors = (
      base: base,
      highlight: dark ? Color.lerp(p.border, p.textSubtle, 0.35)! : p.surface,
      frame: p.borderStrong,
      soft: p.primarySoft,
      onSoft: p.onPrimarySoft,
    );
    if (widget.bare) {
      return Semantics(
        label: widget.label,
        child: ExcludeSemantics(
          child: CustomPaint(
            size: Size.infinite,
            painter: switch (widget.kind) {
              SkeletonKind.document => _DocumentPainter(_controller, colors),
              SkeletonKind.photo => _PhotoPainter(_controller, colors),
              _ => _CompactPainter(_controller, colors),
            },
          ),
        ),
      );
    }
    final motif = switch (widget.kind) {
      SkeletonKind.list => _ListMotif(
        animation: _controller,
        colors: colors,
        rows: widget.rows,
      ),
      SkeletonKind.detail => _Painted(
        height: 320,
        painter: _DetailPainter(_controller, colors),
      ),
      SkeletonKind.thread => _Painted(
        height: 360,
        painter: _ThreadPainter(_controller, colors),
      ),
      SkeletonKind.document => _Centered(
        caption: widget.caption,
        child: SizedBox(
          width: 132,
          height: 172,
          child: CustomPaint(painter: _DocumentPainter(_controller, colors)),
        ),
      ),
      SkeletonKind.photo => _Centered(
        caption: widget.caption,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: CustomPaint(painter: _PhotoPainter(_controller, colors)),
          ),
        ),
      ),
      SkeletonKind.compact => SizedBox(
        height: 48,
        width: double.infinity,
        child: CustomPaint(painter: _CompactPainter(_controller, colors)),
      ),
    };
    return Semantics(
      label: widget.label,
      liveRegion: true,
      child: ExcludeSemantics(child: motif),
    );
  }
}

class const _Painted({
  required final double height,
  required final CustomPainter painter,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenGutter,
      AppSpacing.lg,
      AppSpacing.screenGutter,
      0,
    ),
    child: SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: painter),
    ),
  );
}

class const _Centered({required final Widget child, final String? caption})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.md,
        children: [
          child,
          if (caption case final caption?)
            Text(
              caption,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.palette.textMuted),
            ),
        ],
      ),
    ),
  );
}

class const _ListMotif({
  required final Animation<double> animation,
  required final SkeletonColors colors,
  required final int rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.screenGutter,
      AppSpacing.md,
      AppSpacing.screenGutter,
      0,
    ),
    child: Column(
      children: [
        for (var i = 0; i < rows; i++)
          RuledItem(
            position: RuledPosition.of(i, rows),
            child: SizedBox(
              height: 80,
              width: double.infinity,
              child: CustomPaint(painter: _RowPainter(animation, colors, i)),
            ),
          ),
      ],
    ),
  );
}

class const _GradientSlide(final double t) extends GradientTransform {
  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (2 * t - 1), 0, 0);
}

abstract class _MotifPainter(
  final Animation<double> animation,
  final SkeletonColors colors,
) extends CustomPainter {
  this : super(repaint: animation);

  double get t => animation.value;

  Paint shimmer(Size size) => Paint()
    ..shader = LinearGradient(
      colors: [colors.base, colors.highlight, colors.base],
      stops: const [0.35, 0.5, 0.65],
      transform: _GradientSlide(t),
    ).createShader(Offset.zero & size);

  Paint solid(Color color) => Paint()..color = color;

  Paint stroke(Color color, [double width = 1.2]) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  void bar(Canvas canvas, Paint paint, double x, double y, double w, double h) {
    if (w <= 0) return;
    canvas.drawRRect(
      RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(h / 2)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MotifPainter oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.animation != animation;
}

class _RowPainter(super.animation, super.colors, final int index)
    extends _MotifPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = shimmer(size);
    final cy = size.height / 2;
    const left = AppSpacing.lg;
    canvas.drawCircle(Offset(left + 16, cy), 16, paint);
    const textLeft = left + 32 + AppSpacing.md;
    final available = size.width - textLeft - AppSpacing.lg - 64;
    const widths = [0.72, 0.58, 0.66, 0.5, 0.62];
    bar(
      canvas,
      paint,
      textLeft,
      cy - 18,
      available * widths[index % widths.length],
      11,
    );
    bar(canvas, paint, textLeft, cy - 1, available * 0.45, 8);
    bar(canvas, paint, textLeft, cy + 12, 54, 8);
    bar(canvas, paint, size.width - AppSpacing.lg - 52, cy - 18, 52, 11);
  }
}

class _DetailPainter(super.animation, super.colors) extends _MotifPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = shimmer(size);
    final w = size.width;
    bar(canvas, paint, 0, 0, w * 0.64, 16);
    bar(canvas, paint, 0, 28, w * 0.4, 9);
    bar(canvas, paint, 0, 48, 76, 20);
    bar(canvas, paint, 0, 92, w * 0.92, 9);
    bar(canvas, paint, 0, 108, w * 0.7, 9);
    const top = 144.0;
    const rowHeight = 44.0;
    final frame = RRect.fromLTRBR(
      0.5,
      top,
      w - 0.5,
      top + rowHeight * 4,
      const Radius.circular(AppRadius.md),
    );
    canvas.drawRRect(frame, stroke(colors.base, 1));
    for (var i = 0; i < 4; i++) {
      final y = top + rowHeight * i;
      if (i > 0) {
        canvas.drawLine(
          Offset(AppSpacing.lg, y),
          Offset(w - AppSpacing.lg, y),
          stroke(colors.base, 1),
        );
      }
      final cy = y + rowHeight / 2 - 4;
      bar(canvas, paint, AppSpacing.lg, cy, w * (0.22 + 0.04 * i), 8);
      final value = w * (0.3 - 0.03 * i);
      bar(canvas, paint, w - AppSpacing.lg - value, cy, value, 8);
    }
  }
}

class _ThreadPainter(super.animation, super.colors) extends _MotifPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = shimmer(size);
    final w = size.width;
    const bubbles = [
      (mine: false, width: 0.7, lines: 2),
      (mine: true, width: 0.55, lines: 1),
      (mine: false, width: 0.62, lines: 3),
      (mine: true, width: 0.48, lines: 2),
      (mine: false, width: 0.4, lines: 1),
    ];
    var y = 0.0;
    for (final b in bubbles) {
      final bw = w * b.width;
      final bh = 20.0 + b.lines * 14;
      final x = b.mine ? w - bw : 0.0;
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(
          x,
          y,
          x + bw,
          y + bh,
          topLeft: const Radius.circular(AppRadius.md),
          topRight: const Radius.circular(AppRadius.md),
          bottomLeft: Radius.circular(b.mine ? AppRadius.md : AppRadius.xs),
          bottomRight: Radius.circular(b.mine ? AppRadius.xs : AppRadius.md),
        ),
        stroke(colors.base, 1),
      );
      for (var l = 0; l < b.lines; l++) {
        final lw = (bw - 24) * (l == b.lines - 1 ? 0.6 : 0.92);
        bar(canvas, paint, x + 12, y + 12 + l * 14, lw, 8);
      }
      y += bh + AppSpacing.lg;
      if (y > size.height) break;
    }
  }
}

class _DocumentPainter(super.animation, super.colors) extends _MotifPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fold = w * 0.2;
    final line = math.max(1.5, w * 0.012);
    final page = Path()
      ..moveTo(line, line)
      ..lineTo(w - fold, line)
      ..lineTo(w - line, fold)
      ..lineTo(w - line, h - line)
      ..lineTo(line, h - line)
      ..close();
    canvas.drawPath(page, solid(colors.highlight));
    canvas.drawPath(page, stroke(colors.frame, line));
    final corner = Path()
      ..moveTo(w - fold, line)
      ..lineTo(w - fold, fold)
      ..lineTo(w - line, fold)
      ..close();
    canvas.drawPath(corner, solid(colors.base));
    canvas.drawPath(corner, stroke(colors.frame, line));

    final paint = solid(colors.base);
    final ink = Paint()..color = colors.frame.withValues(alpha: 0.55);
    const targets = [0.5, 0.82, 0.74, 0.86, 0.62, 0.8, 0.44];
    final phase = (t * 1.35).clamp(0.0, 1.0);
    final visible = phase * targets.length;
    final margin = w * 0.12;
    final thickness = math.max(1.5, h * 0.035);
    final step = h * 0.08;
    for (var i = 0; i < targets.length; i++) {
      final y = h * 0.24 + i * step;
      final full = (w - margin * 2) * targets[i];
      bar(canvas, paint, margin, y, full, thickness);
      final fill = Curves.easeOut.transform((visible - i).clamp(0.0, 1.0));
      bar(
        canvas,
        i == 0 ? solid(colors.frame) : ink,
        margin,
        y,
        full * fill,
        thickness,
      );
    }
    if (w < 80) return;

    final badge = RRect.fromLTRBR(
      margin,
      h - 34,
      margin + 40,
      h - 14,
      const Radius.circular(AppRadius.xs),
    );
    canvas.drawRRect(badge, solid(colors.soft));
    final label = TextPainter(
      text: TextSpan(
        text: 'PDF',
        style: TextStyle(
          color: colors.onSoft,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(
      canvas,
      Offset(
        badge.center.dx - label.width / 2,
        badge.center.dy - label.height / 2,
      ),
    );
    label.dispose();
  }
}

class _PhotoPainter(super.animation, super.colors) extends _MotifPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final frame = RRect.fromLTRBR(
      0,
      0,
      w,
      h,
      const Radius.circular(AppRadius.md),
    );
    canvas.save();
    canvas.clipRRect(frame);
    canvas.drawRRect(frame, shimmer(size));
    final ground = solid(colors.frame.withValues(alpha: 0.35));
    canvas.drawPath(
      Path()
        ..moveTo(0, h)
        ..lineTo(w * 0.32, h * 0.48)
        ..lineTo(w * 0.52, h * 0.74)
        ..lineTo(w * 0.68, h * 0.56)
        ..lineTo(w, h)
        ..close(),
      ground,
    );
    final pulse = 0.35 + 0.25 * (1 + math.sin(t * 2 * math.pi)) / 2;
    canvas.drawCircle(
      Offset(w * 0.74, h * 0.28),
      math.min(w, h) * 0.08,
      solid(colors.frame.withValues(alpha: pulse)),
    );
    canvas.restore();
    canvas.drawRRect(frame.deflate(0.5), stroke(colors.base, 1));
  }
}

class _CompactPainter(super.animation, super.colors) extends _MotifPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = shimmer(size);
    final cy = size.height / 2;
    bar(canvas, paint, 0, cy - 12, size.width * 0.62, 10);
    bar(canvas, paint, 0, cy + 4, size.width * 0.38, 8);
    bar(canvas, paint, size.width - 56, cy - 10, 56, 18);
  }
}
