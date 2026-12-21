import 'package:flutter/material.dart';

import '../../../../core/state/load_state.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_section.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/timeline.dart';
import '../models/mandate_overview.dart';

class const MandateHistorySection({
  super.key,
  required final LoadState<MandateOverview> state,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AsyncSection<MandateOverview>(
    title: 'Historique',
    state: state,
    onRetry: onRetry,
    emptyMessage: 'Aucun fait enregistré pour ce mandat.',
    isEmpty: (overview) => overview.history.isEmpty,
    builder: (context, overview) => Timeline(
      entries: [
        for (final event in overview.history)
          TimelineEntry(
            title: event.type.label,
            meta: Formatters.dateLong(event.date),
            body: [
              if (event.amount case final amount?) amount.text,
              if (event.batchNumber case final batch?) 'Lot $batch',
            ].join(' · '),
            tone: PillTone.neutral,
          ),
      ],
    ),
  );
}
