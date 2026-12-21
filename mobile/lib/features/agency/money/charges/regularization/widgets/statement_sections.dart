import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../../../../../core/widgets/ruled_facts.dart';
import '../../common/models/charges_choices.dart';
import '../models/statement.dart';
import 'regularization_text.dart';

class const StatementFacts(final Statement statement, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = statement.summary;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(summary.title, style: theme.textTheme.titleLarge),
            ),
            RegularizationText.statementStatus(summary),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          RegularizationText.balance(summary),
          style: theme.textTheme.titleMedium?.copyWith(
            color: RegularizationText.balanceTone(summary.balance.minor)
                .color(context.palette),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Jours d’occupation',
              value: '${summary.occupiedDays}',
            ),
            KeyValueRow(
              label: 'Quote-part des charges',
              value: summary.shareTotal.text,
            ),
            KeyValueRow(
              label: 'Provisions appelées',
              value: summary.provisionsCalled.text,
            ),
            KeyValueRow(
              label: 'Provisions impayées',
              value: summary.provisionsUnpaid.text,
            ),
            KeyValueRow(
              label: 'Provision mensuelle conseillée',
              value: summary.suggestedMonthlyProvision.text,
            ),
            if (summary.settlement case final settlement?)
              KeyValueRow(label: 'Règlement', value: settlement.label),
            if (summary.notBefore case final date?)
              KeyValueRow(
                label: 'Applicable à partir du',
                value: Formatters.dateLong(date),
              ),
            if (summary.issuedAt case final at?)
              KeyValueRow(label: 'Émis le', value: Formatters.dateTime(at)),
            if (statement.plan case final plan?)
              KeyValueRow(label: 'Échéancier', value: plan.reason),
          ],
        ),
      ],
    );
  }
}

class const StatementLines({
  super.key,
  required final Statement statement,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (statement.lines.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Détail par poste'),
        RuledGroup(
          children: [
            for (final line in statement.lines)
              RegisterRow(
                title: line.label,
                amount: line.share.text,
                subtitle: RegularizationText.joined([
                  choices?.rubricLabel(line.rubric) ?? line.rubric,
                  line.splitLabel,
                ]),
                note: RegularizationText.joined([
                  'Poste ${line.itemAmount.text}',
                  '${line.days} jours',
                  if (line.weight != null)
                    RegularizationText.weight(line.weight, line.denominator),
                ]),
              ),
          ],
        ),
      ],
    );
  }
}

class const StatementFiles({
  super.key,
  required final Statement statement,
  required final bool canShare,
  required final bool busy,
  required final void Function(StatementFile file, bool visible) onToggle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (statement.files.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Justificatifs'),
        RuledGroup(
          children: [
            for (final file in statement.files)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(file.label),
                  subtitle: Text(
                    file.tenantVisible
                        ? file.visibleUntil == null
                              ? 'Visible du locataire'
                              : 'Visible du locataire jusqu’au ${Formatters.dateLong(file.visibleUntil!)}'
                        : 'Non visible du locataire',
                  ),
                  value: file.tenantVisible,
                  onChanged: canShare && !busy
                      ? (value) => onToggle(file, value)
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
