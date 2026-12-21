import 'dart:ui';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'tab_bar_colors.dart';
import 'tab_item.dart';

class const GlassTabBar({
  super.key,
  required final List<TabItem> items,
  required final int index,
  required final ValueChanged<int> onChanged,
}) extends StatefulWidget {
  static const double height = 60;
  static const double bottomGap = 22;

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState()
    extends State<GlassTabBar>
    with TickerProviderStateMixin {
  static const double _inset = 4;
  static const double _lensGrowth = 0.07;
  static const double _lensMagnify = 0.16;
  static const SpringDescription _spring = SpringDescription(
    mass: 1,
    stiffness: 520,
    damping: 34,
  );

  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.index * 1.0,
  );
  late final AnimationController _lens = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    reverseDuration: const Duration(milliseconds: 320),
  );

  int _target = 0;
  bool _held = false;
  bool _dragging = false;
  bool _gliding = false;

  @override
  void initState() {
    super.initState();
    _target = widget.index;
  }

  @override
  void didUpdateWidget(GlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != _target && !_dragging) _glideTo(widget.index);
  }

  @override
  void dispose() {
    _position.dispose();
    _lens.dispose();
    super.dispose();
  }

  bool get _reduceMotion => MediaQuery.disableAnimationsOf(context);

  void _glideTo(int target) {
    _target = target;
    final settled =
        (_position.value - target).abs() < 0.001 && !_position.isAnimating;

    if (settled || _reduceMotion) {
      _position.value = target * 1.0;
      _gliding = false;
      _releaseLens();
      return;
    }

    _gliding = true;
    _lens.forward();
    _position
        .animateWith(
          SpringSimulation(
            _spring,
            _position.value,
            target * 1.0,
            _position.velocity,
          ),
        )
        .whenComplete(() {
          if (!mounted) return;
          _gliding = false;
          _releaseLens();
        });
  }

  void _releaseLens() {
    if (!mounted || _held || _dragging || _gliding) return;
    _lens.reverse();
  }

  int _slotAt(double dx, double slot) =>
      ((dx - _inset) / slot).floor().clamp(0, widget.items.length - 1);

  void _select(int index) {
    if (index == widget.index) {
      _releaseLens();
      return;
    }
    HapticFeedback.selectionClick();
    _glideTo(index);
    widget.onChanged(index);
  }

  void _pressDown() {
    _held = true;
    _lens.forward();
  }

  void _pressUp(double dx, double slot) {
    _held = false;
    _select(_slotAt(dx, slot));
  }

  void _pressCancel() {
    _held = false;
    _releaseLens();
  }

  void _dragStart() {
    _dragging = true;
    _gliding = false;
    _position.stop();
    _lens.forward();
  }

  void _dragUpdate(double delta, double slot) {
    _position.value = (_position.value + delta / slot).clamp(
      0.0,
      (widget.items.length - 1) * 1.0,
    );
  }

  void _dragEnd() {
    _dragging = false;
    _held = false;
    _select(_position.value.round());
    if (_position.value.round() == widget.index) {
      _glideTo(widget.index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = TabBarColors.of(context);
    final count = widget.items.length;

    return SizedBox(
      height: GlassTabBar.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slot = (constraints.maxWidth - 2 * _inset) / count;

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _pressDown(),
            onTapUp: (details) => _pressUp(details.localPosition.dx, slot),
            onTapCancel: _pressCancel,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: (_) => _dragStart(),
            onHorizontalDragUpdate: (details) =>
                _dragUpdate(details.delta.dx, slot),
            onHorizontalDragEnd: (_) => _dragEnd(),
            onHorizontalDragCancel: _dragEnd,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(GlassTabBar.height / 2),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: palette.glass,
                          borderRadius: BorderRadius.circular(
                            GlassTabBar.height / 2,
                          ),
                          border: Border.all(color: palette.glassLine),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: Listenable.merge([_position, _lens]),
                  builder: (context, _) => _lensLayer(palette, slot),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: _inset),
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_position, _lens]),
                      builder: (context, _) => Row(
                        children: [
                          for (var i = 0; i < count; i++)
                            Expanded(
                              child: _Tab(
                                item: widget.items[i],
                                selected: i == widget.index,
                                proximity: (1 - (_position.value - i).abs())
                                    .clamp(0.0, 1.0),
                                lens: _lens.value,
                                magnify: _lensMagnify,
                                onSemanticTap: () => _select(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _lensLayer(TabBarColors palette, double slot) {
    final lens = _lens.value;
    final grow = 1 + _lensGrowth * lens;
    final width = slot * grow;
    final height = (GlassTabBar.height - 2 * _inset) * grow;
    final center = _inset + (_position.value + 0.5) * slot;

    return Positioned(
      left: center - width / 2,
      top: (GlassTabBar.height - height) / 2,
      width: width,
      height: height,
      child: IgnorePointer(
        child: DecoratedBox(
          key: const ValueKey('glass-tab-lens'),
          decoration: BoxDecoration(
            color: Color.lerp(palette.glassPill, palette.glassLens, lens),
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(
              color: Color.lerp(Colors.transparent, palette.glassLine, lens)!,
            ),
          ),
        ),
      ),
    );
  }
}

class const _Tab({
  required final TabItem item,
  required final bool selected,
  required final double proximity,
  required final double lens,
  required final double magnify,
  required final VoidCallback onSemanticTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final palette = TabBarColors.of(context);
    final color = Color.lerp(palette.inkMuted, palette.primaryInk, proximity)!;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      onTap: onSemanticTap,
      child: Center(
        child: Transform.scale(
          scale: 1 + magnify * lens * proximity,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    proximity >= 0.5 ? item.activeIcon : item.icon,
                    size: 22,
                    color: color,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.clip,
                    style: TextStyle(
                      fontSize: 10,
                      height: 13 / 10,
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
