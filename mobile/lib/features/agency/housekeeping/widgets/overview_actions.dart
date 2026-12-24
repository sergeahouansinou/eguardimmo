import 'package:flutter/material.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../shared/planche/planche.dart';
import '../housekeeping_route_names.dart';
import '../models/housekeeping_enums.dart';
import '../viewmodels/housekeeping_overview_viewmodel.dart';

const autoAssignedMessage = 'Tâches auto-assignées';
const nothingToAssignMessage = 'Aucune tâche à assigner';

List<PlancheFilterOption<CleaningStatus?>> statusOptions() => [
  const PlancheFilterOption<CleaningStatus?>(value: null, label: 'Tout'),
  for (final status in CleaningStatus.values)
    PlancheFilterOption<CleaningStatus?>(value: status, label: status.label),
];

Future<void> openCleaningForm(
  BuildContext context,
  HousekeepingOverviewViewModel viewModel,
) async {
  final created = await Navigator.pushNamed<Object?>(
    context,
    HousekeepingRoutes.form,
  );
  if (created == true) await viewModel.load();
}

Future<void> openCleaningTask(
  BuildContext context,
  HousekeepingOverviewViewModel viewModel,
  String id,
) async {
  await Navigator.pushNamed<Object?>(
    context,
    HousekeepingRoutes.task,
    arguments: ResourceArgs(id),
  );
  if (context.mounted) await viewModel.load();
}

Future<void> runAutoAssign(
  BuildContext context,
  HousekeepingOverviewViewModel viewModel,
) async {
  final result = await viewModel.autoAssign();
  if (!context.mounted) return;
  switch (result) {
    case WriteDone():
      showPlancheToast(
        context,
        viewModel.lastAssigned > 0
            ? autoAssignedMessage
            : nothingToAssignMessage,
      );
    case WriteRefused(:final message):
      showPlancheToast(context, message, error: true);
    case WriteIgnored():
      break;
  }
}
