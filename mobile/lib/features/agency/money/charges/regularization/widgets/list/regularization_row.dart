import 'package:flutter/material.dart';

import '../../../../../../../core/models/money.dart';
import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/widgets/status_pill.dart';
import '../../../common/models/charges_enums.dart';
import '../../models/statement_overview.dart';
import '../regularization_text.dart';
import '../shared/regularization_icons.dart';

PillTone balanceTone(int minor) => minor > 0
    ? PillTone.warning
    : minor < 0
    ? PillTone.success
    : PillTone.neutral;

String balanceKindLabel(int minor) => minor > 0
    ? 'Complément'
    : minor < 0
    ? 'Remboursement'
    : 'Équilibré';

/// Libellé et ton du statut d'une régularisation tel que les planches le
/// nomment : « À émettre », « Émis », « Échec ».
(String, PillTone) regularizationStatus(StatementStatus status) =>
    switch (status) {
      StatementStatus.computed => ('À émettre', PillTone.info),
      StatementStatus.issued => ('Émis', PillTone.success),
      StatementStatus.failed => ('Échec', PillTone.danger),
      StatementStatus.superseded => ('Remplacé', PillTone.neutral),
    };

class const RegularizationRow({
  super.key,
  required final StatementRow row,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final tone = balanceTone(row.balance.minor);
    final (statusLabel, statusTone) = regularizationStatus(row.status);
    final kind = balanceKindLabel(row.balance.minor);
    final property = row.propertyName ?? row.unitReference ?? 'Bien';
    final amount = Money(row.balance.minor.abs(), row.balance.currency).text;
    return Semantics(
      button: true,
      label: '$property, ${row.title}, $kind, solde $amount, $statusLabel',
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg - 2,
            vertical: AppSpacing.md,
          ),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.xs + 1,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.sm,
                  children: [
                    Expanded(
                      child: Text(
                        row.unitReference == null
                            ? property
                            : '$property · ${row.unitReference}',
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    Flexible(
                      child: StatusPill(label: kind, tone: tone),
                    ),
                  ],
                ),
                Text(row.title, style: theme.textTheme.bodySmall),
                Row(
                  spacing: AppSpacing.xs + 1,
                  children: [
                    Icon(RegIcons.calendar, size: 14, color: p.textMuted),
                    Expanded(
                      child: Text(
                        RegularizationText.periodRange(
                          row.periodStart,
                          row.periodEnd,
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.sm - 2,
                      children: [
                        Text('Solde :', style: theme.textTheme.bodySmall),
                        Flexible(
                          child: Text(
                            amount,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tone.color(p),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.sm - 2,
                      children: [
                        StatusPill(label: statusLabel, tone: statusTone),
                        if (row.status == StatementStatus.issued)
                          Icon(RegIcons.bell, size: 14, color: p.primary),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
