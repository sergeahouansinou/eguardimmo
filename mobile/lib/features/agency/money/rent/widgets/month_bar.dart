import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon_button.dart';

class const MonthBar({
  super.key,
  required final DateTime month,
  required final ValueChanged<int> onShift,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(color: p.navBackground),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.xs),
          AppIconButton(
            icon: Icons.chevron_left_rounded,
            tooltip: 'Mois précédent',
            onPressed: () => onShift(-1),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Text(
                Formatters.monthYear(month),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          AppIconButton(
            icon: Icons.chevron_right_rounded,
            tooltip: 'Mois suivant',
            onPressed: () => onShift(1),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );
  }
}
