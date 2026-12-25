import 'package:flutter/material.dart';

import 'planche_icons.dart';
import 'planche_style.dart';
import 'planche_tappable.dart';

/// Case à cocher `.chk` : carré de 22 px, rayon 6, coche blanche sur teal.
class const PlancheCheck({
  super.key,
  required final bool value,
  required final ValueChanged<bool>? onChanged,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return Semantics(
      checked: value,
      label: label,
      excludeSemantics: true,
      enabled: change != null,
      onTap: change == null ? null : () => change(!value),
      child: PlancheTappable(
        onTap: change == null ? null : () => change(!value),
        focusRadius: 8,
        builder: (context, pressed) => Opacity(
          opacity: change == null ? .45 : 1,
          child: Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: value ? PlancheColors.accentFill : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: value ? PlancheColors.accent : PlancheColors.control,
                width: 1.5,
              ),
            ),
            child: value
                ? const Icon(
                    PlancheIcons.checkmark,
                    size: 14,
                    color: PlancheColors.onAccent,
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
