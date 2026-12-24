import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/utils/formatters.dart';
import '../../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../../core/widgets/status_pill.dart';
import '../../../common/models/charges_choices.dart';
import '../../models/statement_view.dart';
import '../list/regularization_row.dart';
import '../regularization_text.dart';

String _kindExplanation(int minor) => minor > 0
    ? 'Le locataire doit un complément, réglé par une échéance séparée (quittance).'
    : minor < 0
    ? 'L’agence doit un remboursement au locataire (avoir).'
    : 'Aucun montant à régulariser.';

/// En-tête de la fiche : bien, résultat, locataire, période, décompte, puis
/// provisions, charges réelles et solde.
class const StatementHeaderCard({
  super.key,
  required final StatementView view,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final summary = view.statement.summary;
    final exercise = view.exercise;
    final minor = summary.balance.minor;
    final tone = balanceTone(minor);
    final row = view.row;
    final property =
        row?.propertyName ?? choices?.propertyName(exercise.propertyId);
    final title = RegularizationText.joined([property, row?.unitReference]);
    final decompte = RegularizationText.joined([
      summary.number ?? 'Aperçu non émis',
      if (summary.issuedAt case final at?) 'émis le ${Formatters.dateLong(at)}',
    ]);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: Text(
                title.isEmpty ? 'Bien' : title,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Flexible(
              child: StatusPill(label: balanceKindLabel(minor), tone: tone),
            ),
          ],
        ),
        if (view.tenantName case final name?)
          KeyValueRow(label: 'Locataire', value: name),
        KeyValueRow(
          label: 'Période',
          value: RegularizationText.periodRange(
            exercise.periodStart,
            exercise.periodEnd,
          ),
        ),
        KeyValueRow(label: 'Décompte', value: decompte),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: _Figure(
                  label: 'Provisions',
                  value: summary.provisionsCalled.text,
                ),
              ),
              Expanded(
                child: _Figure(
                  label: 'Charges réelles',
                  value: summary.shareTotal.text,
                  labelColor: minor == 0 ? null : tone.color(p),
                ),
              ),
              Expanded(
                child: _Figure(
                  label: 'Solde',
                  value: summary.balanceAbsolute.text,
                  labelColor: minor == 0 ? null : tone.color(p),
                  valueColor: tone.color(p),
                ),
              ),
            ],
          ),
        ),
        Text(_kindExplanation(minor), style: theme.textTheme.bodySmall),
        const SizedBox(height: AppSpacing.md),
        Divider(height: 1, color: p.border),
      ],
    );
  }
}

class const _Figure({
  required final String label,
  required final String value,
  final Color? labelColor,
  final Color? valueColor,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xxs,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: labelColor),
          ),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}
