import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/ruled_facts.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/timeline.dart';
import '../models/installment.dart';
import '../models/installment_detail.dart';
import '../models/rent_enums.dart';
import '../models/rent_payment.dart';
import 'rent_text.dart';

class const InstallmentAmounts({
  super.key,
  required final Installment installment,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = installment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Montants'),
        RuledFacts(
          children: [
            KeyValueRow(label: 'Loyer hors charges', value: item.rent.text),
            KeyValueRow(
              label: 'Provision de charges',
              value: item.charges.text,
            ),
            if (!item.vat.isZero)
              KeyValueRow(label: 'TVA', value: item.vat.text),
            KeyValueRow(label: 'Total appelé', value: item.total.text),
            if (item.outstanding case final outstanding?)
              KeyValueRow(
                label: 'Reste dû',
                value: outstanding.text,
                emphasized: true,
                tone: outstanding.isZero ? PillTone.success : PillTone.danger,
              ),
          ],
        ),
      ],
    );
  }
}

class const InstallmentFacts({
  super.key,
  required final InstallmentDetail detail,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = detail.installment;
    final lease = detail.lease;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Échéance'),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Période',
              value: RentText.period(item.periodStart, item.periodEnd),
            ),
            KeyValueRow(
              label: 'Date d’échéance',
              value: Formatters.dateLong(item.dueDate),
            ),
            if (lease?.unitLabel case final unit?)
              KeyValueRow(label: 'Bien', value: unit),
            KeyValueRow(
              label: 'Avis d’échéance',
              value: item.notice == null
                  ? 'Non émis'
                  : '${item.notice!.number} · ${Formatters.dateLong(item.notice!.issuedOn)}',
            ),
            KeyValueRow(
              label: 'Quittance',
              value: item.receipt == null
                  ? item.receiptState.label
                  : '${item.receipt!.number} · ${Formatters.dateLong(item.receipt!.issuedOn)}',
            ),
            if (item.cancelledOn case final day?)
              KeyValueRow(
                label: 'Annulée le',
                value: Formatters.dateLong(day),
                tone: PillTone.danger,
              ),
            if (item.cancellationReason case final reason?)
              KeyValueRow(label: 'Motif', value: reason),
            KeyValueRow(label: 'Bail', value: item.leaseReference ?? '—'),
          ],
        ),
      ],
    );
  }
}

class const InstallmentLines({
  super.key,
  required final Installment installment,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (installment.lines.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Lignes de l’appel'),
        RuledGroup(
          children: [
            for (final line in installment.lines)
              RegisterRow(
                title: line.label,
                amount: line.amount.text,
                subtitle: Formatters.dateRange(line.from, line.to),
              ),
          ],
        ),
      ],
    );
  }
}

class const InstallmentPayments({
  super.key,
  required final InstallmentDetail detail,
  required final ValueChanged<RentPayment> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final id = detail.installment.id;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Paiements imputés'),
        if (detail.payments.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs),
            child: Text(
              'Aucun paiement enregistré sur cette échéance.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          RuledGroup(
            children: [
              for (final payment in detail.payments)
                RegisterRow(
                  title: payment.method.label,
                  amount: payment.allocations
                      .firstWhere((a) => a.installmentId == id)
                      .amount
                      .text,
                  subtitle: RentText.joined([
                    'Reçu le ${Formatters.dateLong(payment.receivedOn)}',
                    payment.reference,
                  ]),
                  status: StatusPill(
                    label: payment.status.label,
                    tone: payment.status.tone,
                  ),
                  onTap: () => onOpen(payment),
                ),
            ],
          ),
      ],
    );
  }
}

class const InstallmentTimeline({
  super.key,
  required final InstallmentDetail detail,
  required final DateTime today,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = detail.installment;
    final events = <(DateTime, TimelineEntry)>[
      if (item.issuedOn case final day?)
        (
          day,
          TimelineEntry(
            title: 'Avis d’échéance émis',
            meta: Formatters.dateLong(day),
            trailing: item.notice?.number,
            tone: PillTone.info,
            icon: Icons.mark_email_read_outlined,
          ),
        ),
      for (final payment in detail.payments)
        (
          payment.receivedOn,
          TimelineEntry(
            title: payment.isCancelled
                ? 'Paiement annulé · ${payment.method.label}'
                : 'Paiement · ${payment.method.label}',
            meta: Formatters.dateLong(payment.receivedOn),
            trailing: payment.allocations
                .firstWhere((a) => a.installmentId == item.id)
                .amount
                .text,
            tone: payment.isCancelled ? PillTone.neutral : PillTone.success,
            icon: Icons.payments_outlined,
          ),
        ),
      if (item.receipt case final receipt?)
        (
          receipt.issuedOn,
          TimelineEntry(
            title: 'Quittance émise',
            meta: Formatters.dateLong(receipt.issuedOn),
            trailing: receipt.number,
            tone: PillTone.success,
            icon: Icons.receipt_long_outlined,
          ),
        ),
      if (item.cancelledOn case final day?)
        (
          day,
          TimelineEntry(
            title: 'Échéance annulée',
            meta: Formatters.dateLong(day),
            body: item.cancellationReason,
            tone: PillTone.danger,
            icon: Icons.block_rounded,
          ),
        ),
      if (item.status != InstallmentStatus.cancelled)
        (
          item.dueDate,
          TimelineEntry(
            title: 'Date d’échéance',
            meta: Formatters.dateLong(item.dueDate),
            tone: item.isOverdue ? PillTone.danger : PillTone.neutral,
            icon: Icons.event_outlined,
            upcoming: item.dueDate.isAfter(today),
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Chronologie'),
        Timeline(entries: [for (final event in events) event.$2]),
      ],
    );
  }
}
