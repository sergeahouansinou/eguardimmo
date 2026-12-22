import 'package:flutter/material.dart';

import '../../../../core/widgets/planche/planche.dart';

/// Case à cocher `.chk` suivie de son texte (12/16, couleur principale) ; le
/// texte bascule aussi la case.
class const CheckRow({
  super.key,
  required final bool value,
  required final ValueChanged<bool> onChanged,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        PlancheCheck(value: value, onChanged: onChanged, label: label),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(!value),
            child: ExcludeSemantics(
              child: Text(
                label,
                style: PlancheText.t2.copyWith(color: PlancheColors.text),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
