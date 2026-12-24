import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/invoice_enums.dart';
import '../models/invoice_row.dart';
import 'invoice_labels.dart';
import 'invoicing_icons.dart';

/// Une facture dans la liste : identité et statuts, désignation, dates,
/// totaux, reste dû, puis actions rapides. Toute la tête ouvre la fiche.
class const InvoiceCard({
  super.key,
  required final InvoiceRow row,
  required final VoidCallback onOpen,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final late = row.state == InvoiceState.overdue;
    final open = row.status.isOpen;
    final tax = Money(
      row.totalGross.minor - row.totalNet.minor,
      row.totalGross.currency,
    );
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onOpen,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(row.title, style: theme.textTheme.labelLarge),
                      Text(
                        row.recipientLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpacing.sm,
                    children: [
                      if (late)
                        const StatusPill(
                          label: 'En retard',
                          tone: PillTone.danger,
                        ),
                      StatusPill(
                        label: InvoiceLabels.badge(row.status),
                        tone: InvoiceLabels.badgeTone(row.status),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (row.subject case final subject?) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (row.isDraft)
            const KeyValueRow(label: 'Échéance', value: 'à fixer à l’émission')
          else ...[
            KeyValueRow(
              label: row.issuedOn == null
                  ? 'Émise'
                  : 'Émise le ${Formatters.dateLong(row.issuedOn!)}',
              value: row.dueOn == null
                  ? '—'
                  : 'échéance ${Formatters.dateLong(row.dueOn!)}',
            ),
          ],
          KeyValueRow(
            label: 'Total HT · TVA',
            value: '${row.totalNet.text} · ${tax.text}',
          ),
          const Divider(height: 1),
          KeyValueRow(
            label: 'Total TTC',
            value: row.totalGross.text,
            emphasized: true,
          ),
          if (open && row.outstanding != null)
            KeyValueRow(
              label: 'Reste dû',
              value: row.outstanding!.text,
              tone: PillTone.danger,
            ),
          Row(
            children: [
              if (row.sentAt != null && !row.isDraft) ...[
                Icon(
                  InvoicingIcons.send,
                  size: 14,
                  color: PillTone.success.color(p),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text('Envoyée', style: theme.textTheme.labelSmall),
              ],
              const Spacer(),
              AppIconButton(
                icon: InvoicingIcons.view,
                tooltip: 'Voir la facture',
                onPressed: onOpen,
              ),
              AppIconButton(
                icon: InvoicingIcons.more,
                tooltip: 'Actions pour ${row.title}',
                onPressed: onMore,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
