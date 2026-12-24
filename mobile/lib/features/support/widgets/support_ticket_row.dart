import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../../core/widgets/planche/planche.dart';
import '../models/support_enums.dart';
import '../models/ticket.dart';

PlancheTone ticketPlancheTone(TicketStatus status) => switch (status) {
  TicketStatus.open => PlancheTone.info,
  TicketStatus.waiting => PlancheTone.warning,
  TicketStatus.resolved => PlancheTone.ok,
};

class const SupportTicketRow({
  super.key,
  required final TicketSummary ticket,
  required final DateTime now,
  required final VoidCallback onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final when = Formatters.shortDateTime(ticket.updatedAt, now: now);
    return PlancheRow(
      title: ticket.subject,
      subtitle: '${ticket.reference} · ${ticket.category.label} · $when',
      icon: PlancheIcons.bubbleLeftFill,
      iconTone: ticketPlancheTone(ticket.status),
      badge: PlancheBadge(
        label: ticket.status.label,
        tone: ticketPlancheTone(ticket.status),
      ),
      semanticLabel:
          '${ticket.subject}. ${ticket.reference}. ${ticket.status.label}. '
          '${ticket.category.label}. $when',
      onTap: onOpen,
    );
  }
}
