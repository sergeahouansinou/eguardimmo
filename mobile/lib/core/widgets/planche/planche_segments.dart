import 'package:flutter/material.dart';

import 'planche_style.dart';

/// Commutateur segmenté `.seg` : piste --segment-track, segments égaux de
/// 32 px, le choisi en blanc filet --bx. Toute la hauteur de 44 px est
/// tactile (le segment est retrouvé par la position du doigt).
class const PlancheSegments<T>({
  super.key,
  required final String label,
  required final List<(T, String)> options,
  required final T selected,
  required final ValueChanged<T> onSelected,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (details) {
            final width = box.maxWidth / options.length;
            final index = (details.localPosition.dx / width).floor().clamp(
              0,
              options.length - 1,
            );
            onSelected(options[index].$1);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: PlancheColors.segmentTrack,
                borderRadius: BorderRadius.circular(PlancheLayout.fieldRadius),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: IntrinsicHeight(
                  child: Row(
                    spacing: 2,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (value, text) in options)
                        Expanded(
                          child: _Segment(
                            text: text,
                            on: value == selected,
                            onTap: () => onSelected(value),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Segment({
  required final String text,
  required final bool on,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: on,
      label: text,
      excludeSemantics: true,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? PlancheColors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: on ? Border.all(color: PlancheColors.box) : null,
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            height: 18 / 13,
            fontWeight: on ? FontWeight.w600 : FontWeight.w500,
            color: on ? PlancheColors.text : PlancheColors.text2,
          ),
        ),
      ),
    );
  }
}
