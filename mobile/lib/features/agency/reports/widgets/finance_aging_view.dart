import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/section_card.dart';
import '../models/finance_models.dart';

class const FinanceAgingView({super.key, required final FinanceAging data})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final peak = data.buckets.fold<int>(
      0,
      (top, bucket) => bucket.amount.minor > top ? bucket.amount.minor : top,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.section,
      children: [
        SectionCard(
          title: 'Impayés au ${Formatters.dateLong(data.asOf)}',
          children: [
            KeyValueRow(
              label: 'Total dû',
              value: data.total.text,
              emphasized: true,
            ),
            KeyValueRow(label: 'Échéances concernées', value: '${data.count}'),
          ],
        ),
        SectionCard(
          title: 'Ancienneté des impayés',
          children: [
            for (final bucket in data.buckets)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.xs,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              bucket.bucket.label,
                              style: theme.textTheme.labelMedium,
                            ),
                          ),
                          Text(
                            bucket.amount.text,
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                      ClipRRect(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(AppRadius.pill),
                        ),
                        child: SizedBox(
                          height: 6,
                          child: peak == 0 || bucket.amount.minor == 0
                              ? ColoredBox(color: p.surfaceMuted)
                              : FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: bucket.amount.minor / peak,
                                  child: ColoredBox(
                                    color:
                                        bucket.bucket == AgingBucketKey.over90
                                        ? p.onDangerSoft
                                        : p.link,
                                  ),
                                ),
                        ),
                      ),
                      Text(
                        bucket.count == 0
                            ? 'Aucune échéance'
                            : bucket.count == 1
                            ? '1 échéance'
                            : '${bucket.count} échéances',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
