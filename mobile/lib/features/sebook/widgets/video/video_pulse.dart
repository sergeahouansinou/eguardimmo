import 'package:flutter/material.dart';

import 'video_style.dart';

/// Silhouette de chargement sur fond sombre : le bloc respire doucement, sauf
/// quand le système demande de réduire les animations.
class const VideoPulse({super.key, required final Widget child})
    extends StatefulWidget {
  @override
  State<VideoPulse> createState() => _VideoPulseState();
}

class _VideoPulseState()
    extends State<VideoPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: .45, end: 1).animate(_controller),
      child: widget.child,
    );
  }
}

class const VideoBone({
  super.key,
  required final double height,
  final double? width,
  final double radius = 6,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VideoColors.bone,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
