import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/credit_note_entry.dart';
import 'invoicing_icons.dart';

/// Un avoir du registre : numéro, type, montant, motif, facture d'origine
/// (qui s'ouvre) et date d'émission, avec les actions rapides.
class const CreditNoteCard({
  super.key,
  required final CreditNoteEntry entry,
  required final VoidCallback onOpen,
  required final VoidCallback onOpenOrigin,
  required final VoidCallback onMore,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final row = entry.row;
    final muted = theme.textTheme.bodySmall;
    final issued = row.issuedOn;
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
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
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    StatusPill(
                      label: entry.typeLabel,
                      tone: entry.isFull ? PillTone.neutral : PillTone.info,
                    ),
                    const StatusPill(label: 'Émis', tone: PillTone.success),
                  ],
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(child: Text('Montant TTC', style: muted)),
              Text(row.totalGross.text, style: theme.textTheme.titleMedium),
            ],
          ),
          if (entry.reason case final reason?)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xxs),
                  child: ExcludeSemantics(
                    child: Icon(
                      InvoicingIcons.reason,
                      size: 14,
                      color: p.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(reason, style: muted)),
              ],
            ),
          Row(
            children: [
              Expanded(child: Text('Facture d’origine', style: muted)),
              Flexible(
                child: Semantics(
                  button: true,
                  child: InkWell(
                    onTap: onOpenOrigin,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Text(
                        entry.origin.title,
                        textAlign: TextAlign.end,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: PillTone.success.color(p),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(InvoicingIcons.date, size: 13, color: p.textMuted),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  issued == null
                      ? 'Émis'
                      : 'Émis le ${Formatters.dateLong(issued)}',
                  style: theme.textTheme.labelSmall,
                ),
              ),
              if (entry.isSent)
                Semantics(
                  label: 'Envoyé au destinataire',
                  child: Icon(
                    InvoicingIcons.send,
                    size: 16,
                    color: PillTone.success.color(p),
                  ),
                ),
              AppIconButton(
                icon: InvoicingIcons.view,
                tooltip: 'Voir l’avoir',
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
