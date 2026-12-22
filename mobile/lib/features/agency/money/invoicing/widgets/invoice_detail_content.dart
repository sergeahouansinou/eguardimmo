import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_parts.dart';
import '../viewmodels/invoice_detail_viewmodel.dart';
import 'invoice_activity.dart';
import 'invoice_sections.dart';

/// Corps de la fiche facture : cartouche, lignes, totaux, règlements, avoirs
/// liés, puis l'envoi et l'annulation de la facture.
class const InvoiceDetailContent({
  super.key,
  required final InvoiceFile file,
  required final String? error,
  required final bool canWrite,
  required final bool canCredit,
  required final VoidCallback onSend,
  required final VoidCallback onCancelInvoice,
  required final ValueChanged<InvoicePayment> onCancelPayment,
  required final ValueChanged<InvoiceDetail> onOpenCredit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final invoice = file.invoice;
    final theme = Theme.of(context);
    final muted = theme.textTheme.labelSmall?.copyWith(
      color: context.palette.textMuted,
    );
    const gap = SizedBox(height: AppSpacing.section);
    final hasPayment = invoice.activePayments.isNotEmpty;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        InvoiceHeader(file: file),
        gap,
        InvoiceLinesSection(invoice: invoice),
        gap,
        InvoiceTotalsSection(file: file),
        if (!invoice.isDraft) ...[
          gap,
          PaymentsSection(
            invoice: invoice,
            onCancel: canWrite ? onCancelPayment : null,
          ),
          if (file.creditNotes.isNotEmpty) ...[
            gap,
            CreditNotesSection(
              invoice: invoice,
              creditNotes: file.creditNotes,
              onOpen: onOpenCredit,
            ),
          ],
          if (canWrite) ...[
            gap,
            AppButton(
              label: 'Envoyer',
              style: AppButtonStyle.outline,
              expanded: true,
              onPressed: onSend,
            ),
          ],
          if (canWrite && canCredit && invoice.status.isOpen) ...[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Annuler la facture',
              style: AppButtonStyle.dangerOutline,
              expanded: true,
              onPressed: hasPayment ? null : onCancelInvoice,
            ),
            if (hasPayment)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Un règlement est enregistré : annulez-le d’abord. Une facture n’est jamais supprimée, seulement annulée par avoir.',
                  style: muted,
                ),
              ),
          ],
        ],
        if (error case final message?) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(message: message),
        ],
      ],
    );
  }
}
