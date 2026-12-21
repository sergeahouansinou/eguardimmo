import 'package:flutter/material.dart';

import '../../../../../core/widgets/status_pill.dart';
import '../../../models/intervention_parts.dart';

PillTone eventTone(EventKind kind) => switch (kind) {
  EventKind.declined ||
  EventKind.cancelled ||
  EventKind.visitCancelled ||
  EventKind.visitNoShow ||
  EventKind.approvalExpired ||
  EventKind.quoteRefused ||
  EventKind.emergencyEngaged => PillTone.danger,
  EventKind.approvalRequested ||
  EventKind.visitRescheduleRequested ||
  EventKind.approvalWithdrawn => PillTone.warning,
  EventKind.approved ||
  EventKind.quoteAccepted ||
  EventKind.completed ||
  EventKind.visitDone ||
  EventKind.invoiced ||
  EventKind.closed ||
  EventKind.visitConfirmed => PillTone.success,
  EventKind.reported || EventKind.comment => PillTone.neutral,
  _ => PillTone.info,
};

IconData eventIcon(EventKind kind) => switch (kind) {
  EventKind.comment => Icons.chat_bubble_outline,
  EventKind.supplierAssigned => Icons.handyman_outlined,
  EventKind.visitProposed ||
  EventKind.visitConfirmed ||
  EventKind.visitRescheduleRequested ||
  EventKind.visitDone ||
  EventKind.visitCancelled ||
  EventKind.visitNoShow => Icons.event_outlined,
  EventKind.quoteRecorded ||
  EventKind.quoteSubmitted ||
  EventKind.quoteAccepted ||
  EventKind.quoteRefused => Icons.request_quote_outlined,
  EventKind.approvalRequested ||
  EventKind.approvalDecided ||
  EventKind.approvalExpired ||
  EventKind.approvalWithdrawn ||
  EventKind.approved => Icons.verified_outlined,
  EventKind.invoiced => Icons.receipt_long_outlined,
  EventKind.fileAdded || EventKind.fileShared => Icons.attach_file,
  EventKind.completed || EventKind.closed => Icons.check_circle_outline,
  EventKind.cancelled || EventKind.declined => Icons.block_outlined,
  _ => Icons.circle_outlined,
};

const _withBody = {
  EventKind.comment,
  EventKind.declined,
  EventKind.completed,
  EventKind.closed,
  EventKind.emergencyEngaged,
  EventKind.approvalDecided,
  EventKind.visitRescheduleRequested,
};

bool eventShowsText(EventKind kind) => _withBody.contains(kind);
