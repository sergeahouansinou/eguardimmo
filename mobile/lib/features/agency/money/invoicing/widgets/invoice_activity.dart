import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_parts.dart';
import 'invoicing_icons.dart';
import 'list_parts.dart';

/// Règlements d'une facture : annulés compris (barrés), l'annulation n'est
/// proposée que pour un règlement encore valable.
class const PaymentsSection({
  super.key,
  required final InvoiceDetail invoice,
  required final ValueChanged<InvoicePayment>? onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionLabel(title: 'Règlements · ${invoice.activePayments.length}'),
      if (invoice.payments.isEmpty)
        const EmptyNotice(
          icon: InvoicingIcons.payment,
          title: 'Aucun règlement',
          message: 'Les règlements saisis apparaissent ici.',
        )
      else
        Column(
          spacing: AppSpacing.sm,
          children: [
            for (final payment in invoice.payments)
              _PaymentCard(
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

class const _PaymentCard({
  required final InvoicePayment payment,
  required final VoidCallback? onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final cancelled = payment.isCancelled;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(
                  InvoicingIcons.reason,
                  size: 12,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  payment.reference ?? 'Sans référence',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
              ),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  StatusPill(label: payment.method.label, tone: PillTone.info),
                  if (cancelled) const StatusPill(label: 'Annulé'),
                ],
              ),
            ],
          ),
          Text(
            payment.amount.text,
            style: theme.textTheme.titleMedium?.copyWith(
              decoration: cancelled ? TextDecoration.lineThrough : null,
              color: cancelled ? p.textMuted : null,
            ),
          ),
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(InvoicingIcons.date, size: 13, color: p.textMuted),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Reçu le ${Formatters.dateLong(payment.paidOn)}',
                  style: theme.textTheme.labelSmall,
                ),
              ),
              if (onCancel != null)
                AppIconButton(
                  icon: InvoicingIcons.creditNote,
                  tooltip: 'Annuler le règlement',
                  color: p.onDangerSoft,
                  onPressed: onCancel,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Avoirs émis sur la facture : chacun ouvre sa fiche.
class const CreditNotesSection({
  super.key,
  required final InvoiceDetail invoice,
  required final List<InvoiceDetail> creditNotes,
  required final ValueChanged<InvoiceDetail> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title: 'Avoirs liés · ${creditNotes.length}'),
        Column(
          spacing: AppSpacing.sm,
          children: [
            for (final note in creditNotes)
              InfoCard(
                onTap: () => onOpen(note),
                semanticLabel: 'Avoir ${note.title}',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            note.title,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        const StatusPill(label: 'Émis', tone: PillTone.success),
                      ],
                    ),
                    Text(
                      [
                        ?note.creditReason,
                        if (note.issuedOn case final day?)
                          Formatters.dateLong(day),
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            note.totalGross.minor == invoice.totalGross.minor
                                ? 'Avoir total'
                                : 'Avoir partiel',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: p.textMuted,
                            ),
                          ),
                        ),
                        Text(
                          note.totalGross.text,
                          style: theme.textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
