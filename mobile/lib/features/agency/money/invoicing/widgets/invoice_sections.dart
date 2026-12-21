import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/section_card.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_parts.dart';
import '../viewmodels/invoice_detail_viewmodel.dart';
import 'invoice_labels.dart';

String _day(DateTime? date, [String empty = '—']) =>
    date == null ? empty : Formatters.dateLong(date);

/// Identité de la pièce : numéro, statut, destinataire, dates et envoi.
class const InvoiceHeader({
  super.key,
  required final InvoiceFile file,
  required final VoidCallback? onOpenOrigin,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final invoice = file.invoice;
    final theme = Theme.of(context);
    final p = context.palette;
    final origin = file.origin;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(invoice.title, style: theme.textTheme.titleLarge),
              ),
              StatusPill(
                label: InvoiceLabels.detailStatus(invoice),
                tone: InvoiceLabels.detailTone(invoice),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            file.recipient?.name ?? 'Destinataire non disponible',
            style: theme.textTheme.bodyMedium?.copyWith(color: p.textMuted),
          ),
          if (invoice.isCreditNote) ...[
            if (origin != null)
              KeyValueRow(
                label: 'Facture d’origine',
                value: origin.title,
                tone: PillTone.info,
              ),
            if (invoice.creditReason case final reason?)
              KeyValueRow(label: 'Motif', value: reason),
          ],
          if (invoice.isCreditNote && origin != null && onOpenOrigin != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: onOpenOrigin,
                child: const Text('Voir la facture d’origine'),
              ),
            ),
          KeyValueRow(
            label: invoice.isDraft ? 'Émission' : 'Émise le',
            value: invoice.isDraft ? 'À l’émission' : _day(invoice.issuedOn),
          ),
          if (!invoice.isCreditNote)
            KeyValueRow(
              label: 'Échéance',
              value: _day(
                invoice.dueOn,
                invoice.isDraft ? 'À l’émission' : '—',
              ),
            ),
          if (invoice.serviceFrom != null || invoice.serviceTo != null)
            KeyValueRow(
              label: 'Prestation',
              value: [
                if (invoice.serviceFrom case final from?) 'du ${_day(from)}',
                if (invoice.serviceTo case final to?) 'au ${_day(to)}',
              ].join(' '),
            ),
          if (!invoice.isDraft)
            KeyValueRow(
              label: 'Envoi au destinataire',
              value: invoice.sentAt == null
                  ? 'Non envoyée'
                  : 'Envoyée le ${Formatters.dateLong(invoice.sentAt!.toLocal())}',
            ),
        ],
      ),
    );
  }
}

class const InvoiceLinesSection({
  super.key,
  required final InvoiceDetail invoice,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          title: invoice.isCreditNote ? 'Lignes créditées' : 'Lignes',
        ),
        RuledGroup(
          children: [
            for (final InvoiceLine line in invoice.lines)
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            line.description,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          Money(line.netAmount, invoice.currency).text,
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    Text(line.detail(invoice.currency), style: muted),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Totaux du serveur : TVA par taux, HT, TVA, TTC, puis ce qui a été imputé.
class const InvoiceTotalsSection({super.key, required final InvoiceFile file})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final invoice = file.invoice;
    Money money(int minor) => Money(minor, invoice.currency);
    final credited = file.creditNotes.fold(
      0,
      (sum, note) => sum + note.totalGross.minor,
    );
    final received = invoice.received();
    final origin = file.origin;
    return SectionCard(
      title: invoice.isCreditNote ? 'Montant crédité' : 'Totaux',
      children: [
        for (final tax in invoice.taxes)
          KeyValueRow(
            label: '${tax.label} sur ${money(tax.baseAmount).text}',
            value: money(tax.taxAmount).text,
          ),
        KeyValueRow(label: 'Total HT', value: invoice.totalNet.text),
        KeyValueRow(label: 'Total TVA', value: invoice.totalTax.text),
        KeyValueRow(
          label: 'Total TTC',
          value: invoice.totalGross.text,
          emphasized: true,
        ),
        if (!invoice.isCreditNote && credited > 0)
          KeyValueRow(label: 'Avoirs émis', value: '− ${money(credited).text}'),
        if (!invoice.isCreditNote && received.minor > 0)
          KeyValueRow(label: 'Règlements reçus', value: '− ${received.text}'),
        if (invoice.outstanding case final outstanding?)
          KeyValueRow(
            label: 'Reste dû',
            value: outstanding.text,
            emphasized: true,
          ),
        if (invoice.isCreditNote && origin != null) ...[
          KeyValueRow(
            label: 'Facture d’origine · TTC',
            value: origin.totalGross.text,
          ),
          if (origin.outstanding case final owed?)
            KeyValueRow(label: 'Reste dû sur la facture', value: owed.text),
        ],
      ],
    );
  }
}
