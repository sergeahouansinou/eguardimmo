import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/register_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/timeline.dart' as frise;
import '../models/debt_row.dart';
import '../models/debtor_account.dart';
import '../models/recovery_enums.dart';

String daysLate(int days) => days <= 0
    ? 'Échu aujourd’hui'
    : '$days jour${days > 1 ? 's' : ''} de retard';

PillTone lateTone(int? days) => switch (days) {
  null => PillTone.neutral,
  > 60 => PillTone.danger,
  > 15 => PillTone.warning,
  _ => PillTone.info,
};

PillTone caseTone(CaseStatus status) => switch (status) {
  CaseStatus.open => PillTone.warning,
  CaseStatus.inPlan => PillTone.info,
  CaseStatus.closed => PillTone.success,
  CaseStatus.uncollectible => PillTone.danger,
};

String reminderText(DebtRow debt) => debt.remindersCount == 0
    ? 'Jamais relancé'
    : '${debt.remindersCount} relance${debt.remindersCount > 1 ? 's' : ''}'
          '${debt.lastReminderOn == null ? '' : ' · ${Formatters.dateLong(debt.lastReminderOn!)}'}';

class const DebtCard({
  super.key,
  required final DebtRow debt,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final status = debt.recoveryCase?.status;
    return RegisterRow(
      title: debt.partyName,
      amount: debt.outstanding.text,
      subtitle: [
        debt.leaseReference,
        ?debt.unit?.label,
        ?debt.mandantName,
      ].join(' · '),
      status: status != null
          ? StatusPill(label: status.label, tone: caseTone(status))
          : StatusPill(
              label: debt.daysOverdue == null
                  ? 'En dossier'
                  : daysLate(debt.daysOverdue!),
              tone: lateTone(debt.daysOverdue),
            ),
      note: debt.nextStep?.label ?? reminderText(debt),
      onTap: onTap,
    );
  }
}

List<frise.TimelineEntry> debtTimeline(
  BuildContext context,
  List<DebtTimelineEntry> entries,
) {
  final sorted = [...entries]..sort((a, b) => b.date.compareTo(a.date));
  return [
    for (final entry in sorted)
      switch (entry.kind) {
        DebtTimelineKind.due => frise.TimelineEntry(
          title: entry.type == 'invoice' ? 'Facture échue' : 'Loyer échu',
          meta: Formatters.dateLong(entry.date),
          trailing: entry.amount?.text,
          body: entry.reference,
          tone: PillTone.danger,
          icon: Icons.event_busy_rounded,
        ),
        DebtTimelineKind.reminder => frise.TimelineEntry(
          title: 'Relance envoyée au locataire',
          meta: Formatters.dateLong(entry.date),
          tone: PillTone.info,
          icon: Icons.notifications_active_outlined,
        ),
        DebtTimelineKind.act => frise.TimelineEntry(
          title: ActType.parse(entry.type).label,
          meta: [Formatters.dateLong(entry.date), ?entry.author].join(' · '),
          body: [?entry.reference, ?entry.note].join(' — '),
          tone: PillTone.warning,
          icon: Icons.gavel_rounded,
        ),
      },
  ];
}

class const AgeBucketRows({super.key, required final List<AgeBucket> buckets})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final bucket in buckets)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    bucket.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: p.textMuted,
                    ),
                  ),
                ),
                Text(
                  '${bucket.outstanding.text} · ${bucket.items}',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
