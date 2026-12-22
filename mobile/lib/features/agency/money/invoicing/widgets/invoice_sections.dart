import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_detail.dart';
import '../models/invoice_parts.dart';
import '../viewmodels/invoice_detail_viewmodel.dart';
import 'invoice_labels.dart';

String dayText(DateTime? date, [String empty = '—']) =>
    date == null ? empty : Formatters.dateLong(date);

String sentText(DateTime? sentAt, String unsent) => sentAt == null
    ? unsent
    : 'Envoyé le ${Formatters.dateLong(sentAt.toLocal())}';

/// Cartouche d'une pièce : numéro, destinataire, statuts, puis les lignes
/// clé-valeur propres à la pièce.
class const PieceHeader({
  super.key,
  required final String title,
  required final String subtitle,
  required final List<Widget> pills,
  required final List<Widget> rows,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.titleLarge),
                    ),
                    Text(subtitle, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.sm,
                  children: pills,
                ),
              ),
            ],
          ),
          ...rows,
        ],
      ),
    );
  }
}

String recipientLine(String? name, bool? isCompany) {
  if (name == null) return 'Destinataire non disponible';
  if (isCompany == null) return name;
  return '$name · ${isCompany ? 'société' : 'particulier'}';
}

/// Identité d'une facture ou d'un brouillon : statuts, dates, envoi.
class const InvoiceHeader({super.key, required final InvoiceFile file})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final invoice = file.invoice;
    return PieceHeader(
      title: invoice.title,
      subtitle: recipientLine(file.recipient?.name, file.recipient?.isCompany),
      pills: [
        if (InvoiceLabels.isOverdue(invoice))
          const StatusPill(label: 'En retard', tone: PillTone.danger),
        StatusPill(
          label: InvoiceLabels.badge(invoice.status),
          tone: InvoiceLabels.badgeTone(invoice.status),
        ),
      ],
      rows: [
        KeyValueRow(
          label: 'Émise le',
          value: invoice.isDraft ? 'À l’émission' : dayText(invoice.issuedOn),
        ),
        KeyValueRow(
          label: 'Échéance',
          value: dayText(invoice.dueOn, invoice.isDraft ? 'À l’émission' : '—'),
        ),
        if (invoice.serviceFrom != null || invoice.serviceTo != null)
          KeyValueRow(
            label: 'Prestation',
            value: [
              if (invoice.serviceFrom case final from?) 'du ${dayText(from)}',
              if (invoice.serviceTo case final to?) 'au ${dayText(to)}',
            ].join(' '),
          ),
        if (!invoice.isDraft)
          KeyValueRow(
            label: 'Envoi au destinataire',
            value: sentText(invoice.sentAt, 'Non envoyée'),
            tone: invoice.sentAt == null ? PillTone.warning : PillTone.success,
          ),
      ],
    );
  }
}

/// Lignes d'une pièce : désignation, net, puis quantité × prix · TVA.
class const InvoiceLinesSection({
  super.key,
  required final InvoiceDetail invoice,
  final String title = 'Lignes',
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
        SectionLabel(title: title),
        InfoCard(
          child: Column(
            children: [
              for (final InvoiceLine line in invoice.lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Totaux'),
        InfoCard(
          child: Column(
            children: [
              for (final tax in invoice.taxes)
                KeyValueRow(
                  label: '${tax.label} sur ${money(tax.baseAmount).text}',
                  value: money(tax.taxAmount).text,
                ),
              const Divider(height: 1),
              KeyValueRow(label: 'Total HT', value: invoice.totalNet.text),
              KeyValueRow(label: 'Total TVA', value: invoice.totalTax.text),
              KeyValueRow(
                label: 'Total TTC',
                value: invoice.totalGross.text,
                emphasized: true,
              ),
              if (!invoice.isDraft) ...[
                KeyValueRow(
                  label: 'Avoirs émis',
                  value: '−${file.credited.text}',
                ),
                KeyValueRow(
                  label: 'Règlements reçus',
                  value: '−${invoice.received().text}',
                  tone: PillTone.success,
                ),
                if (invoice.outstanding case final owed?)
                  KeyValueRow(
                    label: 'Reste dû',
                    value: owed.text,
                    tone: PillTone.danger,
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
