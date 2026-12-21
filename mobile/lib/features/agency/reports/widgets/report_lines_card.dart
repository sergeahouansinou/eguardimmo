import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/section_card.dart';
import '../models/report_detail.dart';
import 'report_presentation.dart';

class const ReportLinesCard({super.key, required final ReportDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lines = detail.lines;
    if (lines.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: 'Écritures du compte rendu (${lines.length})',
      children: [for (final line in lines) _LineRow(line)],
    );
  }
}

class const _LineRow(final ReportLine line) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.label, style: theme.textTheme.labelLarge),
                Text(
                  '${line.kind.label} · ${Formatters.dateLong(line.date)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(
            signedAmount(line.amount, line.direction),
            style: theme.textTheme.labelLarge?.copyWith(
              color: line.kind.isInformative ? p.textMuted : null,
            ),
          ),
        ],
      ),
    );
  }
}
