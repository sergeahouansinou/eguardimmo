import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/register_row.dart';
import '../../../core/widgets/status_pill.dart';
import '../models/installment.dart';
import '../models/rent_payment.dart';
import '../models/rent_receipt.dart';

PillTone installmentTone(Installment installment) {
  if (installment.status == InstallmentStatus.paid) return PillTone.success;
  return installment.isOverdue ? PillTone.danger : PillTone.info;
}

String installmentTitle(Installment installment) =>
    'Loyer de ${Formatters.monthYear(installment.periodStart).toLowerCase()}';

class const InstallmentCard({
  super.key,
  required final Installment installment,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final remaining = installment.remaining;
    final late = installment.isOverdue && installment.isOpen;
    return RegisterRow(
      onTap: onTap,
      icon: Icons.calendar_month_outlined,
      iconTone: installmentTone(installment),
      title: installmentTitle(installment),
      amount: installment.total.text,
      subtitle:
          'Échéance le ${Formatters.dateLong(installment.dueDate)} · ${installment.lease.name}',
      status: Wrap(
        spacing: AppSpacing.xs,
        children: [
          StatusPill(
            label: installment.status.label,
            tone: installmentTone(installment),
          ),
          if (late) ...[
            const StatusPill(label: '·', tone: PillTone.danger),
            const StatusPill(label: 'En retard', tone: PillTone.danger),
          ],
        ],
      ),
      note: remaining != null && installment.isOpen
          ? 'Reste dû ${remaining.text}'
          : null,
    );
  }
}

class const PaymentCard({super.key, required final RentPayment payment})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return RegisterRow(
      icon: payment.cancelled ? Icons.undo_rounded : Icons.payments_outlined,
      iconTone: payment.cancelled ? PillTone.neutral : PillTone.success,
      title: payment.method.label,
      amount: payment.amount.text,
      subtitle:
          'Reçu le ${Formatters.dateLong(payment.receivedOn)} · ${payment.lease.name}',
      status: StatusPill(
        label: payment.cancelled ? 'Annulé' : 'Enregistré',
        tone: payment.cancelled ? PillTone.neutral : PillTone.success,
      ),
      note: switch (payment.cancelledOn) {
        final cancelledOn? => 'Annulé le ${Formatters.dateLong(cancelledOn)}',
        null => null,
      },
    );
  }
}

class const ReceiptCard({super.key, required final RentReceipt receipt})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final start = receipt.periodStart;
    return RegisterRow(
      icon: Icons.verified_outlined,
      iconTone: receipt.isVoid ? PillTone.neutral : PillTone.success,
      title: 'Quittance ${receipt.number}',
      amount: receipt.total.text,
      subtitle: [
        ?start == null ? null : Formatters.monthYear(start),
        'émise le ${Formatters.dateLong(receipt.issuedOn)}',
        receipt.lease.name,
      ].join(' · '),
      status: receipt.isVoid
          ? const StatusPill(label: 'Annulée', tone: PillTone.neutral)
          : null,
    );
  }
}
