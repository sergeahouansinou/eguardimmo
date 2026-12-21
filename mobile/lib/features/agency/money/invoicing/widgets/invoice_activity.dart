import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/timeline.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_parts.dart';
import '../viewmodels/invoice_detail_viewmodel.dart';

class const PaymentsSection({
  super.key,
  required final InvoiceDetail invoice,
  required final ValueChanged<InvoicePayment>? onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(color: context.palette.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: 'Règlements · ${invoice.payments.length}'),
        if (invoice.payments.isEmpty)
          InfoCard(child: Text('Aucun règlement enregistré.', style: muted))
        else
          RuledGroup(
            children: [
              for (final payment in invoice.payments)
                _PaymentTile(
                  payment: payment,
                  onCancel: payment.canCancel && onCancel != null
                      ? () => onCancel!(payment)
                      : null,
                ),
            ],
          ),
      ],
    );
  }
}

class const _PaymentTile({
  required final InvoicePayment payment,
  required final VoidCallback? onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cancelled = payment.isCancelled;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  payment.method.label,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Text(
                payment.amount.text,
                style: theme.textTheme.labelLarge?.copyWith(
                  decoration: cancelled ? TextDecoration.lineThrough : null,
                  color: cancelled ? context.palette.textMuted : null,
                ),
              ),
            ],
          ),
          Text(
            [
              'Reçu le ${Formatters.dateLong(payment.paidOn)}',
              ?payment.reference,
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
          if (cancelled)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xxs),
              child: StatusPill(label: 'Annulé', tone: PillTone.danger),
            ),
          if (onCancel != null)
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Annuler ce règlement',
                style: AppButtonStyle.ghost,
                onPressed: onCancel,
              ),
            ),
        ],
      ),
    );
  }
}

class const CreditNotesSection({
  super.key,
  required final List<InvoiceDetail> creditNotes,
  required final ValueChanged<InvoiceDetail> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(title: 'Avoirs liés · ${creditNotes.length}'),
      RuledGroup(
        children: [
          for (final note in creditNotes)
            RegisterRow(
              title: note.title,
              amount: note.totalGross.text,
              subtitle: [
                ?note.creditReason,
                if (note.issuedOn case final day?) Formatters.dateLong(day),
              ].join(' · '),
              onTap: () => onOpen(note),
            ),
        ],
      ),
    ],
  );
}

/// Chronologie reconstituée des dates fournies par le serveur.
class const InvoiceTimeline({super.key, required final InvoiceFile file})
    extends StatelessWidget {
  static List<TimelineEntry> entries(InvoiceFile file) {
    final invoice = file.invoice;
    final events = <(DateTime, TimelineEntry, bool)>[];
    void add(DateTime? at, TimelineEntry entry, {bool exact = true}) {
      if (at != null) events.add((at, entry, exact));
    }

    add(
      invoice.createdAt?.toLocal(),
      TimelineEntry(
        title: invoice.isCreditNote ? 'Avoir établi' : 'Brouillon créé',
        icon: Icons.edit_outlined,
      ),
    );
    if (!invoice.isDraft) {
      add(
        invoice.issuedOn,
        TimelineEntry(
          title: '${invoice.title} émise',
          trailing: invoice.totalGross.text,
          tone: PillTone.info,
          icon: Icons.check_rounded,
        ),
        exact: false,
      );
    }
    add(
      invoice.sentAt?.toLocal(),
      const TimelineEntry(
        title: 'Envoyée par e-mail',
        tone: PillTone.info,
        icon: Icons.mail_outline_rounded,
      ),
    );
    add(
      invoice.overdueFlaggedAt?.toLocal(),
      const TimelineEntry(
        title: 'Passée en retard',
        tone: PillTone.danger,
        icon: Icons.schedule_rounded,
      ),
    );
    for (final payment in invoice.payments) {
      add(
        payment.recordedAt?.toLocal() ?? payment.paidOn,
        TimelineEntry(
          title: 'Règlement reçu · ${payment.method.label}',
          trailing: payment.amount.text,
          tone: PillTone.success,
          icon: Icons.payments_outlined,
        ),
        exact: payment.recordedAt != null,
      );
      add(
        payment.cancelledAt?.toLocal(),
        TimelineEntry(
          title: 'Règlement annulé',
          trailing: payment.amount.text,
          tone: PillTone.danger,
          icon: Icons.undo_rounded,
        ),
      );
    }
    for (final note in file.creditNotes) {
      add(
        note.createdAt?.toLocal() ?? note.issuedOn,
        TimelineEntry(
          title: '${note.title} émis',
          trailing: note.totalGross.text,
          tone: PillTone.warning,
          icon: Icons.assignment_return_outlined,
        ),
        exact: note.createdAt != null,
      );
    }
    events.sort((a, b) => a.$1.compareTo(b.$1));
    return [
      for (final (at, entry, exact) in events)
        TimelineEntry(
          title: entry.title,
          meta: exact ? Formatters.dateTime(at) : Formatters.dateLong(at),
          trailing: entry.trailing,
          tone: entry.tone,
          icon: entry.icon,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = entries(file);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Chronologie'),
        if (items.isEmpty)
          const InfoCard(child: Text('Aucun événement enregistré.'))
        else
          InfoCard(child: Timeline(entries: items)),
      ],
    );
  }
}
