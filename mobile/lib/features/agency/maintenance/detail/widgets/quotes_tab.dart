import 'package:flutter/material.dart';

import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../models/intervention_detail.dart';
import '../../../models/intervention_parts.dart';
import '../flows/quote_flows.dart';
import '../models/quantity.dart';
import 'detail_widgets.dart';

PillTone quoteTone(QuoteStatus status) => switch (status) {
  QuoteStatus.accepted => PillTone.success,
  QuoteStatus.submitted => PillTone.info,
  QuoteStatus.received => PillTone.warning,
  QuoteStatus.refused || QuoteStatus.expired => PillTone.danger,
  QuoteStatus.superseded => PillTone.neutral,
};

class const QuotesTab({
  super.key,
  required final InterventionDetail detail,
  required final QuoteFlows quoteFlows,
  required final void Function(InterventionQuote quote) onAccept,
  required final bool canAct,
  required final Widget approvals,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final comparable = detail.quotes
        .where((q) => q.status.acceptable || q.status == QuoteStatus.accepted)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canAct && detail.supplierPartyId == null)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.lg),
            child: InlineMessage(
              message: 'Assignez d’abord un prestataire : un devis est toujours rattaché à lui.',
              tone: PillTone.info,
            ),
          )
        else if (canAct && comparable > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.lg),
            child: Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Comparer les devis',
                style: AppButtonStyle.outline,
                onPressed: () => quoteFlows.compare(context),
              ),
            ),
          ),
        DetailSection(
          title: 'Devis reçus',
          trailing: canAct && detail.supplierPartyId != null
              ? AppIconButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Nouveau devis',
                  onPressed: () => quoteFlows.create(context),
                )
              : null,
          emptyMessage: 'Aucun devis pour le moment.',
          rows: [
            for (final quote in detail.quotes)
              DetailRow(
                child: QuoteEntry(
                  quote: quote,
                  canAct: canAct,
                  flows: quoteFlows,
                  onAccept: onAccept,
                ),
              ),
          ],
        ),
        approvals,
      ],
    );
  }
}

class const QuoteEntry({
  super.key,
  required final InterventionQuote quote,
  required final bool canAct,
  required final QuoteFlows flows,
  required final void Function(InterventionQuote quote) onAccept,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final currency = quote.totalGross.currency;
    final dates = [
      'Émis le ${Formatters.dateLong(quote.issuedOn)}',
      if (quote.validUntil case final until?)
        'valable jusqu’au ${Formatters.dateLong(until)}',
      if (quote.proposedOn case final on?)
        'exécution proposée le ${Formatters.dateLong(on)}',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        TitleAmount(
          title: quote.reference,
          amount: '${quote.totalGross.text} TTC',
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            StatusPill(
              label: quote.status.label,
              tone: quoteTone(quote.status),
            ),
            MutedText(quote.kind.label),
            if (quote.supplierName case final name?) MutedText(name),
          ],
        ),
        MutedText(dates),
        if (quote.message case final message?)
          Text(message, style: Theme.of(context).textTheme.bodyMedium),
        for (final line in quote.lines)
          MutedText(
            '${line.label} · ${Quantity.format(line.quantityMilli)}${line.unit == null ? '' : ' ${line.unit}'} × ${Formatters.money(line.unitPrice, currency: currency)} HT',
          ),
        if (quote.totalNet != null && quote.totalTax != null)
          MutedText('HT ${quote.totalNet!.text} · TVA ${quote.totalTax!.text}'),
        if (canAct)
          RowActions(
            children: [
              if (quote.status == QuoteStatus.received) ...[
                AppButton(
                  label: 'Modifier le devis',
                  style: AppButtonStyle.ghost,
                  onPressed: () => flows.edit(context, quote),
                ),
                AppButton(
                  label: 'Soumettre au propriétaire',
                  style: AppButtonStyle.ghost,
                  onPressed: () => flows.submit(context, quote),
                ),
              ],
              if (quote.status.acceptable) ...[
                AppButton(
                  label: 'Accepter ce devis',
                  style: AppButtonStyle.ghost,
                  onPressed: () => onAccept(quote),
                ),
                AppButton(
                  label: 'Refuser',
                  style: AppButtonStyle.ghost,
                  onPressed: () => flows.refuse(context, quote),
                ),
              ],
            ],
          ),
      ],
    );
  }
}
