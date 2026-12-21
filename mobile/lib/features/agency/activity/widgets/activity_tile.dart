import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/activity_entry.dart';

class const ActivityTile({
  super.key,
  required final ActivityEntry entry,
  required final DateTime now,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final subject = entry.subject?.label;
    return RegisterRow(
      title: entry.label,
      subtitle: subject == null
          ? entry.actor.display
          : '${entry.actor.display} · $subject',
      status: StatusPill(label: entry.typeLabel, tone: entry.typeTone),
      note: Formatters.shortDateTime(entry.occurredAt, now: now),
      onTap: onOpen,
      semanticLabel:
          '${entry.typeLabel}, ${entry.label}, ${entry.actor.display}',
    );
  }
}
