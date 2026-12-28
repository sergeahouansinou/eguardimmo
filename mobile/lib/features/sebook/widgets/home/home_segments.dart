import 'package:flutter/material.dart';

import 'home_style.dart';

/// Commutateur segmenté de la maquette, à choix obligatoire.
class const HomeSegments<T>({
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
      child: Container(
        height: 34,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: HomeColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, text) in options)
              Flexible(
                child: _Segment(
                  text: text,
                  on: value == selected,
                  onTap: () => onSelected(value),
                ),
              ),
          ],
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
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minWidth: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? HomeColors.card : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: on ? Border.all(color: HomeColors.control) : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                color: on ? HomeColors.accentDark : HomeColors.text2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
