import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/utils/formatters.dart';
import '../models/online_payment_row.dart';
import '../models/payment_query.dart';
import '../models/rent_enums.dart';
import '../models/rent_payment.dart';
import 'reg/reg_parts.dart';
import 'reg/reg_style.dart';

RegTone methodTone(String label) => switch (label) {
  'Virement' || 'Carte' => RegTone.info,
  'Espèces' => RegTone.warning,
  'Prélèvement' => RegTone.success,
  _ => RegTone.neutral,
};

class const _PaymentHead({
  required final String reference,
  required final String method,
  required final bool cancelled,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 6,
    children: [
      Icon(RentIcons.reference, size: 12, color: context.palette.textSubtle),
      Expanded(
        child: Text(
          reference,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: RegText.tertiary(context),
        ),
      ),
      BadgeText(label: method, tone: methodTone(method)),
      if (cancelled) const BadgeText(label: 'Annulé', tone: RegTone.neutral),
    ],
  );
}

class const _Amount({required final String text, required final bool struck})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: RegText.amount(context, size: 18).copyWith(
      decoration: struck ? TextDecoration.lineThrough : null,
      color: struck ? context.palette.textSubtle : null,
    ),
  );
}

class const ManualPaymentCard({
  super.key,
  required final PaymentListRow row,
  required final bool canCancel,
  required final VoidCallback onInstallment,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final payment = row.row.payment;
    final dead = payment.isCancelled;
    final reason = payment.cancellationReason;
    return RegCard(
      children: [
        _PaymentHead(
          reference: payment.reference ?? 'Sans référence',
          method: payment.method.label,
          cancelled: dead,
        ),
        _Amount(text: payment.amount.text, struck: dead),
        Kvr(label: 'Locataire', value: row.row.tenant),
        Kvr(label: 'Propriété', value: row.row.unit ?? '—'),
        Kvr(label: 'Imputé sur', value: row.imputation),
        if (dead && reason != null)
          Kvr(label: 'Annulé · motif', value: reason, tone: RegTone.danger),
        if (payment.note case final note?)
          Text(note, style: RegText.tertiary(context)),
        QuickActions(
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(
                RentIcons.calendar,
                size: 13,
                color: context.palette.textSubtle,
              ),
              Flexible(
                child: Text(
                  'Reçu le ${Formatters.dateLong(payment.receivedOn)}',
                  style: RegText.tertiary(context),
                ),
              ),
            ],
          ),
          actions: [
            QuickIcon(
              icon: RentIcons.eye,
              tooltip: 'Voir l’échéance',
              onPressed: onInstallment,
            ),
            if (!dead &&
                payment.method != PaymentMethod.chargeCredit &&
                canCancel)
              QuickIcon(
                icon: RentIcons.cancelPayment,
                tooltip: 'Annuler le paiement',
                color: RegTone.danger.color(context.palette),
                onPressed: onCancel,
              ),
          ],
        ),
      ],
    );
  }
}

class const OnlinePaymentCard({super.key, required final OnlinePaymentRow row})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final failed = row.status == OnlineStatus.failed;
    final tone = switch (row.status) {
      OnlineStatus.failed => RegTone.danger,
      OnlineStatus.succeeded => RegTone.success,
      _ => null,
    };
    final status = [row.status.label, ?row.failureCode].join(' · ');
    return RegCard(
      children: [
        _PaymentHead(
          reference: row.leaseReference ?? 'Sans référence',
          method: row.methodLabel,
          cancelled: false,
        ),
        _Amount(text: row.amount.text, struck: false),
        Kvr(label: 'Locataire', value: row.tenantName ?? '—'),
        Kvr(label: 'Propriété', value: row.unitLabel ?? '—'),
        Kvr(
          label: 'Statut',
          value: status,
          tone: failed ? RegTone.danger : tone,
        ),
        QuickActions(
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(
                RentIcons.calendar,
                size: 13,
                color: context.palette.textSubtle,
              ),
              Flexible(
                child: Text(
                  'Créé le ${Formatters.dateLong(row.createdAt)}',
                  style: RegText.tertiary(context),
                ),
              ),
            ],
          ),
          actions: const [],
        ),
      ],
    );
  }
}

class const HistoryPaymentCard({
  super.key,
  required final RentPayment payment,
  required final bool canCancel,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final dead = payment.isCancelled;
    return RegCard(
      children: [
        _PaymentHead(
          reference: payment.reference ?? 'Sans référence',
          method: payment.method.label,
          cancelled: dead,
        ),
        _Amount(text: payment.amount.text, struck: dead),
        if (dead && payment.cancellationReason != null)
          Kvr(
            label: 'Annulé · motif',
            value: payment.cancellationReason!,
            tone: RegTone.danger,
          ),
        QuickActions(
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(
                RentIcons.calendar,
                size: 13,
                color: context.palette.textSubtle,
              ),
              Flexible(
                child: Text(
                  'Reçu le ${Formatters.dateLong(payment.receivedOn)}',
                  style: RegText.tertiary(context),
                ),
              ),
            ],
          ),
          actions: [
            if (!dead && canCancel && payment.canCancel)
              QuickIcon(
                icon: RentIcons.cancelPayment,
                tooltip: 'Annuler le paiement',
                color: RegTone.danger.color(context.palette),
                onPressed: onCancel,
              ),
          ],
        ),
      ],
    );
  }
}
