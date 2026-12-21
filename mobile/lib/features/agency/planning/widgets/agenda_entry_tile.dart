import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/agenda_entry.dart';

class const AgendaEntryTile({
  super.key,
  required final AgendaEntry entry,
  required final bool conflicted,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final (kind, tone, subtitle, note) = switch (entry) {
      EventEntry(:final occurrence) => (
        occurrence.kind.label,
        PillTone.info,
        [
          occurrence.placeLabel,
          if (occurrence.attendees.isNotEmpty)
            occurrence.attendees
                .map((a) => a.name)
                .whereType<String>()
                .join(', '),
        ].where((text) => text.isNotEmpty).join(' · '),
        occurrence.allDay ? 'Toute la journée' : occurrence.startTime,
      ),
      VisitEntry(:final visit) => (
        'Visite · ${visit.status.label}',
        PillTone.warning,
        [visit.reference, ?visit.supplierName, ?visit.location].join(' · '),
        visit.slot.label,
      ),
      TaskEntry(:final task) => (
        'Tâche · ${task.status.label}',
        task.isOverdue ? PillTone.danger : PillTone.neutral,
        [
          ?task.assigneeName,
          task.placeLabel,
        ].where((text) => text.isNotEmpty).join(' · '),
        'À échéance',
      ),
    };
    return RegisterRow(
      title: entry.title,
      subtitle: subtitle.isEmpty ? null : subtitle,
      note: note,
      semanticLabel: conflicted ? '${entry.title}. Conflit.' : null,
      status: Wrap(
        spacing: AppSpacing.sm,
        children: [
          StatusPill(label: kind, tone: tone),
          if (conflicted)
            const StatusPill(label: 'Conflit', tone: PillTone.danger),
        ],
      ),
      onTap: onTap,
    );
  }
}
