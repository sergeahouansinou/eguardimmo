import '../../../core/widgets/status_pill.dart';
import '../models/support_enums.dart';

PillTone ticketTone(TicketStatus status) => switch (status) {
  TicketStatus.open => PillTone.info,
  TicketStatus.waiting => PillTone.warning,
  TicketStatus.resolved => PillTone.success,
};
