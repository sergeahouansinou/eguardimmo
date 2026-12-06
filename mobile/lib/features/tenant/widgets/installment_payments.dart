import 'package:flutter/material.dart';

import '../../../core/models/money.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/amount_meter.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/timeline.dart';
import '../models/installment.dart';
import '../models/rent_payment.dart';
import '../viewmodels/rent_history_viewmodels.dart';

/// Règlement d'une échéance : jauge payé / reste quand le serveur le donne,
/// puis la chronologie avis → échéance → paiements → quittance.
class const InstallmentPayments({
  super.key,
  required final Installment installment,
  required final PaymentsViewModel payments,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final all = payments.state.dataOrNull;
    final mine = <(RentPayment, Money)>[
      for (final payment in all ?? const <RentPayment>[])
        if (payment.allocations?[installment.id] case final share?)
          (payment, share),
    ];
    final unknown = all?.any((p) => p.allocations == null) ?? false;
    final outstanding = installment.outstanding;
    final paid = installment.paid;
    final today = DateUtils.dateOnly(DateTime.now());
    final dated = <(DateTime, TimelineEntry)>[
      if (installment.notice case final notice?)
        (
          notice.issuedOn,
          TimelineEntry(
            title: 'Avis d’échéance émis',
            meta: '${notice.number} · ${Formatters.dateLong(notice.issuedOn)}',
            icon: Icons.description_outlined,
            tone: PillTone.info,
          ),
        ),
      (
        installment.dueDate,
        TimelineEntry(
          title: 'Date d’échéance',
          meta: Formatters.dateLong(installment.dueDate),
          trailing: installment.total.text,
          icon: Icons.event_outlined,
          tone: installment.isOverdue && installment.isOpen
              ? PillTone.danger
              : PillTone.neutral,
          upcoming: installment.dueDate.isAfter(today),
        ),
      ),
      for (final (payment, share) in mine)
        (
          payment.receivedOn,
          TimelineEntry(
            title: payment.cancelled
                ? 'Paiement annulé'
                : 'Paiement reçu · ${payment.method.label}',
            meta: Formatters.dateLong(payment.receivedOn),
            trailing: share.text,
            icon: payment.cancelled ? Icons.undo_rounded : Icons.check_rounded,
            tone: payment.cancelled ? PillTone.neutral : PillTone.success,
          ),
        ),
      if (installment.receipt case final receipt?)
        (
          receipt.issuedOn,
          TimelineEntry(
            title: 'Quittance émise',
            meta:
                '${receipt.number} · ${Formatters.dateLong(receipt.issuedOn)}',
            icon: Icons.verified_outlined,
            tone: PillTone.success,
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final note = all == null
        ? (payments.state.isLoading
              ? 'Chargement des paiements…'
              : 'Paiements indisponibles pour le moment.')
        : mine.isEmpty
        ? (unknown
              ? 'L’imputation des paiements n’est pas disponible.'
              : 'Aucun paiement imputé sur cette échéance.')
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (paid != null && installment.total.minor > 0) ...[
          const SectionLabel(title: 'Règlement'),
          RuledItem(
            position: RuledPosition.only,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: AmountMeter(
                ratio: paid.minor / installment.total.minor,
                doneLabel: 'Payé',
                doneValue: paid.text,
                restLabel: 'Reste',
                restValue: outstanding!.text,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.section),
        ],
        const SectionLabel(title: 'Chronologie'),
        const SizedBox(height: AppSpacing.xs),
        Timeline(entries: [for (final (_, entry) in dated) entry]),
        if (note != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            note,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.palette.textMuted,
            ),
          ),
        ],
      ],
    );
  }
}
