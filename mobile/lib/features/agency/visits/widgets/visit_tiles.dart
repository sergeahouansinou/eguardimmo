import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/visit_format.dart';
import '../models/visit_occurrence.dart';
import '../models/visit_status.dart';

PillTone visitTone(VisitStatus status) => switch (status) {
  VisitStatus.planned => PillTone.info,
  VisitStatus.confirmed => PillTone.success,
  VisitStatus.done => PillTone.neutral,
  VisitStatus.noShow => PillTone.warning,
};

class const VisitTile({
  super.key,
  required final VisitOccurrence visit,
  required final DisplayMode mode,
  required final bool showDay,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = visit.place;
    final day = showDay ? VisitFormat.dayShort(visit.day) : null;
    final detail = [?day, ?place].join(' · ');
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: visit.who,
        trailing: visit.when,
        subtitle: [
          visit.status.label,
          if (detail.isNotEmpty) detail,
        ].join(' · '),
        onTap: onTap,
      );
    }
    return RegisterRow(
      title: visit.who,
      amount: visit.when,
      subtitle: detail.isEmpty ? null : detail,
      status: StatusPill(
        label: visit.status.label,
        tone: visitTone(visit.status),
      ),
      note: visit.durationMinutes == null
          ? null
          : VisitChoices.duration(visit.durationMinutes!),
      onTap: onTap,
    );
  }
}
