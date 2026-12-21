import 'package:flutter/material.dart';

import 'home_style.dart';

/// Commutateur segmenté de la maquette. Sans [allowClear] le choix est
/// obligatoire ; avec, retoucher l'option choisie la désélectionne.
class const HomeSegments<T>({
  super.key,
  required final String label,
  required final List<(T, String)> options,
  required final T? selected,
  required final ValueChanged<T?> onSelected,
  final Map<T, IconData> icons = const {},
  final bool allowClear = true,
  final bool compact = false,
}) extends StatelessWidget {
  bool get _scales => compact && icons.isEmpty;

  Widget _wrap(Widget segment) => _scales ? segment : Flexible(child: segment);

  @override
  Widget build(BuildContext context) {
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (value, text) in options)
          _wrap(
            _Segment(
              text: text,
              icon: icons[value],
              compact: compact,
              on: value == selected,
              onTap: () =>
                  onSelected(value == selected && allowClear ? null : value),
            ),
          ),
      ],
    );
    return Semantics(
      container: true,
      label: label,
      child: Container(
        height: compact ? 28 : 34,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: HomeColors.surface,
          borderRadius: BorderRadius.circular(10),
        ),
        child: _scales ? FittedBox(fit: BoxFit.scaleDown, child: row) : row,
      ),
    );
  }
}

class const _Segment({
  required final String text,
  required final IconData? icon,
  required final bool compact,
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
          constraints: BoxConstraints(minWidth: compact ? 32 : 36),
          padding: EdgeInsets.symmetric(
            horizontal: icon == null ? (compact ? 9 : 12) : 8,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? HomeColors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: on ? Border.all(color: HomeColors.control) : null,
          ),
          child: icon != null
              ? Icon(
                  icon,
                  size: compact ? 16 : 18,
                  color: on ? HomeColors.accentDark : HomeColors.text2,
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: compact ? 12 : 13,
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
