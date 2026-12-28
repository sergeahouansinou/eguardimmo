import 'package:flutter/material.dart';

import '../../models/review.dart';
import '../home/home_segments.dart';
import '../home/home_select.dart';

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
        HomeSelect(
          label: 'Filtrer les avis',
          options: [
            for (final option in ReviewFilter.values)
              '${option.label} (${summary.countFor(option)})',
          ],
          selected: ReviewFilter.values.indexOf(filter),
          onSelected: (index) => onFilter(ReviewFilter.values[index]),
        ),
        HomeSegments<ReviewSort>(
          label: 'Trier les avis',
          options: [
            for (final option in ReviewSort.values) (option, option.label),
          ],
          selected: sort,
          onSelected: onSort,
        ),
      ],
    );
  }
}
