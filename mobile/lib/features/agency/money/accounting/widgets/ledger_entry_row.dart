import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../display/ledger_format.dart';
import '../models/accounting_labels.dart';
import '../models/ledger_row.dart';

/// Écriture du relevé : nature et journal, locataire et libellé, date et
/// pièce, puis montant (D ou C) et solde du locataire.
class const LedgerEntryRow({
  super.key,
  required final LedgerRow row,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final line = row.line;
    final amountColor = row.isDebit ? p.onDangerSoft : p.onSuccessSoft;
    final balanceColor = line.balance.minor >= 0
        ? p.onSuccessSoft
        : p.onDangerSoft;
    final side = row.isDebit ? 'D' : 'C';
    final width = MediaQuery.sizeOf(context).width;
    return InfoCard(
      onTap: onTap,
      semanticLabel:
          '${row.kind.label}, ${row.who}, ${line.label}, $side ${row.amount.text}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    StatusPill(label: row.kind.label, tone: row.kind.tone),
                    StatusPill(label: AccountingLabels.journal(line.journal)),
                  ],
                ),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: row.who,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      TextSpan(text: ' · ${line.label}'),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
                Text(
                  '${ledgerDay(line.date)} · ${line.reference}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width * .45),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: AppSpacing.xxs,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$side : ${row.amount.text}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: amountColor,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'S : ${line.balance.text}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: balanceColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
