import 'package:flutter/material.dart';

import '../../shared/planche/planche.dart';
import '../models/housekeeping_enums.dart';
import '../viewmodels/housekeeping_overview_viewmodel.dart';

class const RoomFilter({
  super.key,
  required final HousekeepingOverviewViewModel viewModel,
  required final CleaningOverview overview,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PlancheStatusFilter<RoomCondition?>(
    semanticLabel: 'Filtrer par état de chambre',
    options: [
      const PlancheFilterOption(value: null, label: 'Toutes'),
      for (final condition in RoomCondition.values)
        PlancheFilterOption(
          value: condition,
          label: condition.label,
          count: overview.roomCount(condition),
        ),
    ],
    selected: viewModel.roomFilter,
    isSet: viewModel.roomFilter != null,
    onSelected: (condition) {
      final current = viewModel.roomFilter;
      if (condition == current) return;
      viewModel.toggleRoomFilter(condition ?? current!);
    },
  );
}
