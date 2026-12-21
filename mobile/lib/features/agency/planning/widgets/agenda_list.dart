import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/state_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/agenda_conflicts.dart';
import '../models/agenda_entry.dart';
import '../models/agenda_period.dart';
import '../viewmodels/agenda_viewmodel.dart';
import 'agenda_entry_tile.dart';
import 'conflict_sheet.dart';
import 'planning_support.dart';

/// Entrées de la période regroupées par jour. En vue semaine, chaque jour est
/// listé, vide ou non ; en vue jour ou mois, seuls les jours occupés le sont.
class const AgendaList({
  super.key,
  required final AgendaData data,
  required final AgendaLayer layer,
  required final DateTime today,
  required final VoidCallback onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final entry in data.entries)
        if (layer.includes(entry)) entry,
    ];
    final banner = data.conflicts.isEmpty
        ? null
        : _ConflictBanner(count: data.conflicts.count, report: data.conflicts);
    if (shown.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        children: [
          ?banner,
          const SizedBox(
            height: 320,
            child: StateMessage(message: 'Rien de prévu sur cette période'),
          ),
        ],
      );
    }
    final days = data.period.scope == AgendaScope.week
        ? data.period.days
        : [
            for (final day in {for (final entry in shown) entry.day}) day,
          ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.md,
        AppSpacing.screenGutter,
        AppSpacing.screenGutter,
      ),
      children: [
        if (banner != null) ...[banner, const SizedBox(height: AppSpacing.lg)],
        for (final day in days) ...[
          _DayHeading(day: day, today: today),
          _DayEntries(
            entries: [
              for (final entry in shown)
                if (entry.day == day) entry,
            ],
            data: data,
            showEmpty: data.period.scope == AgendaScope.week,
            onChanged: onChanged,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ],
    );
  }
}

class const _DayHeading({
  required final DateTime day,
  required final DateTime today,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = DateFormat('EEEE d MMMM', Formatters.locale).format(day);
    final label = '${text[0].toUpperCase()}${text.substring(1)}';
    final isToday = day == today;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: isToday
                      ? context.palette.link
                      : context.palette.textMuted,
                ),
              ),
            ),
          ),
          if (isToday)
            const StatusPill(label: 'Aujourd’hui', tone: PillTone.info),
        ],
      ),
    );
  }
}

class const _DayEntries({
  required final List<AgendaEntry> entries,
  required final AgendaData data,
  required final bool showEmpty,
  required final VoidCallback onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return showEmpty
          ? Text(
              'Aucun',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: context.palette.textMuted),
            )
          : const SizedBox.shrink();
    }
    return RuledGroup(
      children: [
        for (final entry in entries)
          AgendaEntryTile(
            entry: entry,
            conflicted: data.conflicts.concerns(entry.key),
            onTap: () async {
              await _open(context, entry);
              onChanged();
            },
          ),
      ],
    );
  }

  static Future<Object?> _open(BuildContext context, AgendaEntry entry) =>
      switch (entry) {
        EventEntry(:final occurrence) => openEvent(context, occurrence.eventId),
        VisitEntry(:final visit) => openIntervention(
          context,
          visit.interventionId,
        ),
        TaskEntry(:final task) => openTask(context, task.id),
      };
}

class const _ConflictBanner({
  required final int count,
  required final ConflictReport report,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      InlineMessage(
        tone: PillTone.warning,
        message: count == 1
            ? '1 conflit repéré sur cette période.'
            : '$count conflits repérés sur cette période.',
      ),
      AppButton(
        label: 'Pourquoi ?',
        style: AppButtonStyle.ghost,
        onPressed: () => showAppSheet<void>(
          context,
          builder: (_) => ConflictSheet(report: report),
        ),
      ),
    ],
  );
}
