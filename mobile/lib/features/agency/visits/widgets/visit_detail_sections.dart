import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled_facts.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/visit_event.dart';
import '../models/visit_format.dart';
import '../models/visit_status.dart';
import 'visit_tiles.dart';

class const FactWithAction({
  super.key,
  required final String label,
  required final String value,
  required final String actionLabel,
  required final VoidCallback onAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xxs,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.palette.textMuted,
                ),
              ),
              Text(value, style: theme.textTheme.labelMedium),
            ],
          ),
          AppButton(
            label: actionLabel,
            style: AppButtonStyle.ghost,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

class const VisitHeadline({super.key, required final VisitEvent event})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cancelled = event.isCancelled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          event.prospectName ?? event.title,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        StatusPill(
          label: cancelled ? 'Annulée' : event.status.label,
          tone: cancelled ? PillTone.danger : visitTone(event.status),
        ),
        if (event.isRecurring) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Événement récurrent : toute modification vaut pour la série.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}

class const VisitWhenFacts({super.key, required final VisitEvent event})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RuledFacts(
      children: [
        KeyValueRow(label: 'Date', value: VisitFormat.dayLong(event.startsOn)),
        KeyValueRow(
          label: 'Heure',
          value: VisitFormat.timeRange(event.startTime, event.durationMinutes),
        ),
        KeyValueRow(
          label: 'Rappel',
          value: VisitChoices.reminder(event.reminderOffsetMinutes),
        ),
        if (event.notes case final notes? when notes.trim().isNotEmpty)
          KeyValueRow(label: 'Notes', value: notes.trim()),
      ],
    );
  }
}

class const VisitReportFacts({super.key, required final VisitEvent event})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final report = event.report?.trim();
    return RuledFacts(
      children: [
        KeyValueRow(
          label: 'Issue',
          value: event.status.hasOutcome
              ? event.status.label
              : 'Pas encore saisie',
          tone: event.status.hasOutcome ? visitTone(event.status) : null,
        ),
        if (event.reportedAt case final at?)
          KeyValueRow(
            label: 'Saisi le',
            value: Formatters.dateTime(at.toLocal()),
          ),
        KeyValueRow(
          label: 'Compte rendu',
          value: report == null || report.isEmpty ? 'Aucun' : report,
        ),
      ],
    );
  }
}
