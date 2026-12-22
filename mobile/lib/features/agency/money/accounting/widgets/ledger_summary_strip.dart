import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/info_card.dart';
import '../models/ledger_view.dart';

/// Trois chiffres de la période : solde, débits, crédits.
class const LedgerSummaryStrip({super.key, required final LedgerView view})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InfoCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Cell(label: 'Solde de la période', value: view.balance.text),
          const SizedBox(width: AppSpacing.sm),
          _Cell(label: 'Débits', value: view.debit.text, color: p.onDangerSoft),
          const SizedBox(width: AppSpacing.sm),
          _Cell(
            label: 'Crédits',
            value: view.credit.text,
            color: p.onSuccessSoft,
          ),
        ],
      ),
    );
  }
}

class const _Cell({
  required final String label,
  required final String value,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: context.palette.textMuted,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: theme.textTheme.labelLarge?.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
