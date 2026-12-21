import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/tenant_rent.dart';

String installmentTitle(TenantInstallment item) =>
    Formatters.dateRange(item.periodStart, item.periodEnd);

PillTone installmentTone(TenantInstallment item) => switch (item.status) {
  InstallmentStatus.paid => PillTone.success,
  InstallmentStatus.cancelled || InstallmentStatus.upcoming => PillTone.neutral,
  _ => item.isOverdue ? PillTone.danger : PillTone.warning,
};

class const TenantPaymentsTab({
  super.key,
  required final List<TenantInstallment> installments,
  required final List<TenantPayment> payments,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: 'Échéances (${installments.length})'),
        if (installments.isEmpty)
          Text('Aucune échéance.', style: muted)
        else
          RuledColumn(
            children: [
              for (final item in installments)
                CompactRow(
                  title: installmentTitle(item),
                  subtitle:
                      '${item.leaseReference} · échéance ${Formatters.dateLong(item.dueDate)}',
                  trailing:
                      item.status == InstallmentStatus.paid ||
                          item.outstanding == null
                      ? item.total.text
                      : 'Reste ${item.outstanding!.text}',
                  trailingColor: installmentTone(item) == PillTone.danger
                      ? context.palette.danger
                      : null,
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.lg),
        SectionLabel(title: 'Paiements reçus (${payments.length})'),
        if (payments.isEmpty)
          Text('Aucun paiement enregistré.', style: muted)
        else
          RuledColumn(
            children: [
              for (final payment in payments)
                CompactRow(
                  title: Formatters.dateLong(payment.receivedOn),
                  subtitle: [
                    payment.method.label,
                    ?payment.reference,
                    if (payment.cancelled) 'annulé',
                  ].join(' · '),
                  trailing: payment.amount.text,
                ),
            ],
          ),
      ],
    );
  }
}

class const TenantDocumentsTab({
  super.key,
  required final List<TenantInstallment> installments,
  required final void Function(String title, String path) onOpen,
  required final String Function(TenantInstallment) noticePath,
  required final String Function(DocumentRef) receiptPath,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: context.palette.textMuted);
    final notices = [
      for (final item in installments)
        if (item.notice != null) item,
    ];
    final receipts = [
      for (final item in installments)
        if (item.receipt != null) item,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: 'Avis d’échéance (${notices.length})'),
        if (notices.isEmpty)
          Text('Aucun avis d’échéance émis.', style: muted)
        else
          RuledColumn(
            children: [
              for (final item in notices)
                CompactRow(
                  title: item.notice!.number,
                  subtitle:
                      '${installmentTitle(item)} · émis le ${Formatters.dateLong(item.notice!.issuedOn)}',
                  onTap: () => onOpen(item.notice!.number, noticePath(item)),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.lg),
        SectionLabel(title: 'Quittances (${receipts.length})'),
        if (receipts.isEmpty)
          Text('Aucune quittance émise.', style: muted)
        else
          RuledColumn(
            children: [
              for (final item in receipts)
                CompactRow(
                  title: item.receipt!.number,
                  subtitle:
                      '${installmentTitle(item)} · émise le ${Formatters.dateLong(item.receipt!.issuedOn)}',
                  onTap: () =>
                      onOpen(item.receipt!.number, receiptPath(item.receipt!)),
                ),
            ],
          ),
      ],
    );
  }
}
