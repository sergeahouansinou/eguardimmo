import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../common/models/charges_choices.dart';
import '../../models/statement.dart';
import '../../models/statement_view.dart';
import '../regularization_text.dart';
import '../shared/reg_section_title.dart';

String keyLabel(StatementLine line) => line.weight == null
    ? line.splitLabel
    : '${line.splitLabel} ${RegularizationText.weight(line.weight, line.denominator).replaceAll(' ', '')}';

class const _AmountLine({
  required final Widget label,
  required final String amount,
  required final bool first,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm - 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Expanded(child: label),
            Text(
              amount,
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sections « Provisions » et « Charges réelles » de la fiche.
class const StatementCharges({
  super.key,
  required final StatementView view,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final summary = view.statement.summary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RegSectionTitle('Provisions'),
        _AmountLine(
          first: true,
          label: Text(
            'Provisions de charges ${view.exercise.periodStart.year}',
            style: theme.textTheme.bodySmall?.copyWith(color: p.text),
          ),
          amount: summary.provisionsCalled.text,
        ),
        if (view.statement.lines.isNotEmpty) ...[
          const RegSectionTitle('Charges réelles'),
          for (final (i, line) in view.statement.lines.indexed)
            _AmountLine(
              first: i == 0,
              label: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.label,
                    style: theme.textTheme.bodySmall?.copyWith(color: p.text),
                  ),
                  Text(
                    RegularizationText.joined([
                      choices?.rubricLabel(line.rubric) ?? line.rubric,
                      keyLabel(line),
                    ]),
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
              amount: line.share.text,
            ),
        ],
      ],
    );
  }
}
