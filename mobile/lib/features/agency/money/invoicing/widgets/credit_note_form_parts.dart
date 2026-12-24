import 'package:flutter/material.dart';

import '../../../../../core/models/money.dart';
import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../models/credit_note_context.dart';
import '../models/invoice_parts.dart';
import '../models/quantity.dart';
import 'choice_parts.dart';

/// Lignes de la facture avec la quantité à créditer de chacune (au plus le
/// restant) ; chaque pas retire ou ajoute une unité.
class const CreditLinesCard({
  super.key,
  required final CreditNoteContext context,
  required final Map<String, int> quantities,
  required final void Function(String lineId, int direction) onStep,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext buildContext) {
    final theme = Theme.of(buildContext);
    final p = buildContext.palette;
    return InfoCard(
      child: Column(
        children: [
          for (final InvoiceLine line in context.invoice.lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          line.description,
                          style: theme.textTheme.labelLarge,
                        ),
                        Text(
                          '${Money(line.unitPrice, context.currency).text} HT · '
                          '${line.taxCategory.rateText(line.taxRatePcm)} · '
                          '${Milli.formatQuantity(context.remainingMilli(line))} restant',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  QuantityStepper(
                    quantity: Milli.formatQuantity(quantities[line.id] ?? 0),
                    onMinus: (quantities[line.id] ?? 0) > 0
                        ? () => onStep(line.id, -1)
                        : null,
                    onPlus:
                        (quantities[line.id] ?? 0) <
                            context.remainingMilli(line)
                        ? () => onStep(line.id, 1)
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Totaux annoncés de l'avoir (indicatifs : le serveur recalcule) et reste dû
/// de la facture après l'avoir.
class const CreditTotalsCard({
  super.key,
  required final CreditPreview preview,
  required final Money outstanding,
  required final bool full,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final after = Money(
      outstanding.minor > preview.gross.minor
          ? outstanding.minor - preview.gross.minor
          : 0,
      outstanding.currency,
    );
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (full)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'Avoir du solde dû de la facture, toutes lignes et taux au prorata.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else ...[
            KeyValueRow(label: 'Total HT', value: preview.net.text),
            KeyValueRow(label: 'Total TVA', value: preview.tax.text),
          ],
          KeyValueRow(
            label: 'Total TTC crédité',
            value: preview.gross.text,
            emphasized: true,
          ),
          KeyValueRow(
            label: 'Reste dû après l’avoir',
            value: after.text,
            tone: PillTone.success,
          ),
        ],
      ),
    );
  }
}
