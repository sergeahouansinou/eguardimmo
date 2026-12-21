import 'package:flutter/material.dart';

import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/lead.dart';

class const LeadTile({
  super.key,
  required final Lead lead,
  required final DisplayMode mode,
  required final DateTime now,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final received = Formatters.shortDateTime(lead.createdAt, now: now);
    final who = '${lead.requesterName} · ${lead.requestedSlot}';
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: lead.listingName,
        trailing: received,
        subtitle: '${lead.status.label} · $who',
        onTap: onTap,
      );
    }
    return RegisterRow(
      title: lead.listingName,
      amount: received,
      subtitle: [who, ?lead.excerpt].join('\n'),
      status: StatusPill(
        label: lead.status.label,
        tone: lead.isNew ? PillTone.warning : PillTone.neutral,
      ),
      onTap: onTap,
    );
  }
}
