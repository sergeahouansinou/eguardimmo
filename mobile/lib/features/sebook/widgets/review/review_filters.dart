import 'package:flutter/material.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../models/review.dart';
import '../home/home_segments.dart';
import '../home/home_style.dart';

/// Filtre par note (pastilles défilantes) et tri (commutateur segmenté).
class const ReviewFilters({
  super.key,
  required final ReviewSummary summary,
  required final ReviewFilter filter,
  required final ReviewSort sort,
  required final ValueChanged<ReviewFilter> onFilter,
  required final ValueChanged<ReviewSort> onSort,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            spacing: 8,
            children: [
              for (final option in ReviewFilter.values)
                _FilterChip(
                  label: '${option.label} (${summary.countFor(option)})',
                  selected: option == filter,
                  onTap: () => onFilter(option),
                ),
            ],
          ),
        ),
        HomeSegments<ReviewSort>(
          label: 'Trier les avis',
          options: [
            for (final option in ReviewSort.values) (option, option.label),
          ],
          selected: sort,
          allowClear: false,
          onSelected: (value) {
            if (value != null) onSort(value);
          },
        ),
      ],
    );
  }
}

class const _FilterChip({
  required final String label,
  required final bool selected,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? HomeColors.chipSelected : HomeColors.card,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: selected
                      ? HomeColors.accent
                      : EgBrightness.pick(
                          const Color(0xFFDDE4E5),
                          EgTokens.darkBorderDefault,
                        ),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? HomeColors.accentDark : HomeColors.text2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
