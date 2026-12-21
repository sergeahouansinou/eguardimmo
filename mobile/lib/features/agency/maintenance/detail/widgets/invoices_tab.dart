import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../models/intervention_detail.dart';
import '../flows/invoice_flows.dart';
import '../models/quantity.dart';
import 'detail_widgets.dart';

class const InvoicesTab({
  super.key,
  required final InterventionDetail detail,
  required final InvoiceFlows flows,
  required final bool canAct,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final canCreate = canAct && InvoiceFlows.canCreate(detail);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canCreate)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Enregistrer une facture',
                onPressed: () => flows.create(context),
              ),
            ),
          )
        else if (canAct && detail.invoices.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.lg),
            child: InlineMessage(
              message: 'Une facture s’enregistre quand les travaux sont terminés et qu’un prestataire est assigné.',
              tone: PillTone.info,
            ),
          ),
        DetailSection(
          title: 'Factures du prestataire',
          emptyMessage: 'Aucune facture pour le moment.',
          rows: [
            for (final invoice in detail.invoices)
              DetailRow(
                child: _InvoiceEntry(
                  invoice: invoice,
                  flows: flows,
                  canAct: canAct,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class const _InvoiceEntry({
  required final InterventionInvoice invoice,
  required final InvoiceFlows flows,
  required final bool canAct,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final live = !invoice.isCancelled;
    final dates = [
      'Facture du ${Formatters.dateLong(invoice.invoiceOn)}',
      if (invoice.dueOn case final due?)
        'échéance le ${Formatters.dateLong(due)}',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        TitleAmount(
          title: invoice.number,
          amount: '${invoice.totalGross.text} TTC',
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            StatusPill(
              label: invoice.status.label,
              tone: invoice.isCancelled
                  ? PillTone.danger
                  : invoice.status == InvoiceStatus.allocated
                  ? PillTone.success
                  : PillTone.warning,
            ),
            if (invoice.exceedsApprovedAmount)
              const StatusPill(
                label: 'Dépasse le montant engagé',
                tone: PillTone.danger,
              ),
          ],
        ),
        MutedText(dates),
        MutedText('HT ${invoice.totalNet.text} · TVA ${invoice.totalTax.text}'),
        for (final tax in invoice.taxes)
          MutedText(
            'TVA ${Quantity.format(tax.ratePcm)} % : base ${tax.base.text}, taxe ${tax.tax.text}',
          ),
        if (live)
          MutedText(
            'Imputé ${invoice.allocated.text} · Réglé ${invoice.paid.text}',
          ),
        for (final allocation in invoice.activeAllocations)
          _Line(
            text:
                'Imputation ${allocation.target.label} : ${allocation.share.text}${allocation.wearBasisPoints > 0 ? ' (vétusté ${allocation.wearBasisPoints / 100} %)' : ''}',
            action: canAct && live
                ? AppButton(
                    label: 'Annuler',
                    style: AppButtonStyle.ghost,
                    onPressed: () =>
                        flows.cancelAllocation(context, allocation),
                  )
                : null,
          ),
        for (final payment in invoice.activePayments)
          _Line(
            text:
                'Règlement ${payment.method.label.toLowerCase()} du ${Formatters.dateLong(payment.paidOn)} : ${payment.amount.text}${payment.reference == null ? '' : ' · ${payment.reference}'}',
            action: canAct && live
                ? AppButton(
                    label: 'Annuler',
                    style: AppButtonStyle.ghost,
                    onPressed: () => flows.cancelPayment(context, payment),
                  )
                : null,
          ),
        if (canAct && live)
          RowActions(
            children: [
              if (invoice.status == InvoiceStatus.recorded &&
                  invoice.toAllocate.minor > 0)
                AppButton(
                  label: 'Imputer',
                  style: AppButtonStyle.ghost,
                  onPressed: () => flows.allocate(context, invoice),
                ),
              if (invoice.outstanding.minor > 0)
                AppButton(
                  label: 'Régler',
                  style: AppButtonStyle.ghost,
                  onPressed: () => flows.pay(context, invoice),
                ),
              if (invoice.activeAllocations.isEmpty &&
                  invoice.activePayments.isEmpty)
                AppButton(
                  label: 'Annuler la facture',
                  style: AppButtonStyle.ghost,
                  onPressed: () => flows.cancel(context, invoice),
                ),
            ],
          ),
      ],
    );
  }
}

class const _Line({required final String text, final Widget? action})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      ?action,
    ],
  );
}
