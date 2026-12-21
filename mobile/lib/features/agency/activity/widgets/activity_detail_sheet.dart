import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/activity_entry.dart';
import '../models/activity_values.dart';
import '../services/activity_service.dart';
import '../viewmodels/activity_detail_viewmodel.dart';

Future<void> showActivityDetail(
  BuildContext context, {
  required String organization,
  required ActivityEntry entry,
}) => showAppSheet<void>(
  context,
  builder: (sheetContext) => ChangeNotifierProvider(
    create: (_) => ActivityDetailViewModel(
      context.read<ActivityService>(),
      organization,
      entry.id,
    )..load(),
    child: _DetailBody(entry: entry),
  ),
);

class const _DetailBody({required final ActivityEntry entry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ActivityDetailViewModel>();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(entry.label, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.xs),
        Align(
          alignment: Alignment.centerLeft,
          child: StatusPill(label: entry.typeLabel, tone: entry.typeTone),
        ),
        const SizedBox(height: AppSpacing.md),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Date',
              value: Formatters.dateTime(entry.occurredAt.toLocal()),
            ),
            KeyValueRow(label: 'Acteur', value: entry.actor.display),
            if (entry.device case final device?)
              KeyValueRow(label: 'Appareil', value: device),
            if (entry.ip case final ip?)
              KeyValueRow(label: 'Origine', value: ip),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SizedBox(
          child: AsyncBody<ActivityDetail>(
            skeleton: SkeletonKind.compact,
            state: viewModel.state,
            onRetry: viewModel.load,
            builder: (context, detail) => _Extras(detail: detail),
          ),
        ),
      ],
    );
  }
}

class const _Extras({required final ActivityDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final reference = detail.reference;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reference != null)
          RuledFacts(
            children: [KeyValueRow(label: 'Référence', value: reference)],
          ),
        if (detail.changes.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(title: 'Modifications'),
          RuledFacts(
            children: [
              for (final entry in detail.changes.entries)
                KeyValueRow(
                  label: entry.key,
                  value: ActivityValues.change(entry.value),
                ),
            ],
          ),
        ],
        if (detail.metadata.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(title: 'Informations'),
          RuledFacts(
            children: [
              for (final entry in detail.metadata.entries)
                KeyValueRow(
                  label: entry.key,
                  value: ActivityValues.describe(entry.value),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
