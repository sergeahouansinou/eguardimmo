import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_palette.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/utils/formatters.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../core/widgets/register_row.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../../../../../core/widgets/ruled_facts.dart';
import '../../../../../../core/widgets/status_pill.dart';
import '../../common/models/charges_choices.dart';
import '../models/exercise.dart';
import '../models/exercise_view.dart';
import '../models/statement_summary.dart';
import 'regularization_text.dart';
import 'regularization_tiles.dart';

class const ExerciseHeader({
  super.key,
  required final ExerciseDetail detail,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final exercise = detail.exercise;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          choices?.propertyName(exercise.propertyId) ?? 'Bien',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: Text(
                RegularizationText.period(
                  exercise.periodStart,
                  exercise.periodEnd,
                ),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: context.palette.textMuted,
                ),
              ),
            ),
            RegularizationText.exerciseStatus(exercise),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        RuledFacts(
          children: [
            KeyValueRow(
              label: 'Postes de charges',
              value: '${detail.items.length}',
            ),
            KeyValueRow(
              label: 'Décomptes',
              value: '${detail.statements.length}',
            ),
            if (exercise.computedAt case final at?)
              KeyValueRow(label: 'Calculé le', value: Formatters.dateTime(at)),
            if (exercise.issuedAt case final at?)
              KeyValueRow(label: 'Émis le', value: Formatters.dateTime(at)),
            if (exercise.prescriptionAcknowledged)
              const KeyValueRow(
                label: 'Prescription',
                value: 'Risque reconnu',
                tone: PillTone.warning,
              ),
          ],
        ),
      ],
    );
  }
}

class const ExerciseAttention({
  super.key,
  required final ExerciseDetail detail,
  required final bool canRetry,
  required final bool busy,
  required final void Function(StatementSummary statement) onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final failed = detail.failed;
    if (failed.isEmpty && detail.excluded.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        const SectionLabel(title: 'Points d’attention'),
        for (final lease in detail.excluded)
          InlineMessage(message: lease.label, tone: PillTone.warning),
        for (final statement in failed) ...[
          InlineMessage(
            message:
                statement.failureText ??
                'Le décompte ${statement.title} est à reprendre.',
          ),
          if (canRetry)
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Reprendre l’émission',
                style: AppButtonStyle.outline,
                loading: busy,
                onPressed: busy ? null : () => onRetry(statement),
              ),
            ),
        ],
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class const ExerciseItems({
  super.key,
  required final ExerciseView view,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = view.detail.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Postes de charges'),
        if (view.detail.hasSupplierInvoice)
          const Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.sm),
            child: InlineMessage(
              message: 'Ces postes viennent de factures fournisseurs : ils sont en lecture seule.',
              tone: PillTone.info,
            ),
          ),
        if (items.isEmpty)
          Text(
            'Aucun poste : ajoutez les charges de l’exercice avant de calculer.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          RuledGroup(
            children: [
              for (final item in items)
                RegisterRow(
                  title: item.label,
                  amount: item.amount.text,
                  subtitle: RegularizationText.joined([
                    choices?.rubricLabel(item.rubric) ?? item.rubric,
                    view.targetLabel(item),
                  ]),
                  note: RegularizationText.joined([
                    'Part propriétaire ${item.ownerShare.text}',
                    '${item.sources.length} source${item.sources.length > 1 ? 's' : ''}',
                    if (item.consumptions.isNotEmpty)
                      '${item.consumptions.length} relevé${item.consumptions.length > 1 ? 's' : ''}',
                  ]),
                ),
            ],
          ),
      ],
    );
  }
}

class const ExerciseStatements({
  super.key,
  required final ExerciseDetail detail,
  required final void Function(StatementSummary statement) onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (detail.statements.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Décomptes des locataires'),
        RuledGroup(
          children: [
            for (final statement in detail.statements)
              statementSummaryTile(
                context,
                statement,
                RegularizationText.joined([
                  '${statement.occupiedDays} jours',
                  'Quote-part ${statement.shareTotal.text}',
                  RegularizationText.balance(statement),
                ]),
                () => onOpen(statement),
              ),
          ],
        ),
      ],
    );
  }
}
