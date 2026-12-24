import 'package:flutter/material.dart';

import 'planche_style.dart';

typedef PlancheTappableBuilder = Widget Function(
  BuildContext context,
  bool pressed,
);

/// Zone tactile des composants : cible d'au moins 44 px, retour d'appui,
/// anneau de focus clavier et sémantique de bouton.
class const PlancheTappable({
  super.key,
  required final VoidCallback? onTap,
  required final PlancheTappableBuilder builder,
  final String? semanticLabel,
  final String? tooltip,
  final bool selected = false,
  final double minWidth = PlancheLayout.tap,
  final double minHeight = PlancheLayout.tap,
  final double focusRadius = 12,
  final bool fill = false,
}) extends StatefulWidget {
  @override
  State<PlancheTappable> createState() => _PlancheTappableState();
}

class _PlancheTappableState() extends State<PlancheTappable> {
  bool _pressed = false;
  bool _focused = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    final enabled = onTap != null;
    final label = widget.semanticLabel;
    Widget content = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: widget.minWidth,
        minHeight: widget.minHeight,
      ),
      child: widget.fill
          ? SizedBox(
              width: double.infinity,
              child: widget.builder(context, _pressed),
            )
          : Align(
              widthFactor: 1,
              heightFactor: 1,
              child: widget.builder(context, _pressed),
            ),
    );
    if (_focused) {
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.focusRadius),
          border: Border.all(color: PlancheColors.accent, width: 2),
        ),
        child: content,
      );
    }
    content = FocusableActionDetector(
      enabled: enabled,
      mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onShowFocusHighlight: (value) {
        if (mounted) setState(() => _focused = value);
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        child: content,
      ),
    );
    content = Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: label,
      excludeSemantics: label != null,
      onTap: onTap,
      child: content,
    );
    final tip = widget.tooltip;
    if (tip == null) return content;
    return Tooltip(message: tip, excludeFromSemantics: true, child: content);
  }
}
