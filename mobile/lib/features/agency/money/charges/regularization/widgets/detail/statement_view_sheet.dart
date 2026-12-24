import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../../core/widgets/app_sheet.dart';
import '../../../../../../../core/widgets/key_value_row.dart';
import '../../../../../../../core/widgets/status_pill.dart';
import '../../../common/models/charges_choices.dart';
import '../../models/statement.dart';
import '../list/regularization_row.dart';
import '../shared/regularization_icons.dart';
import 'statement_charges.dart';

Future<void> showStatementBreakdown(
  BuildContext context, {
  required Statement statement,
  required ChargesChoices? choices,
}) => showAppSheet<void>(
  context,
  builder: (_) => _Breakdown(statement: statement, choices: choices),
);

class const _Breakdown({
  required final Statement statement,
  required final ChargesChoices? choices,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final summary = statement.summary;
    final minor = summary.balance.minor;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          spacing: AppSpacing.sm,
          children: [
            Icon(RegIcons.document, size: 20, color: p.primary),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Décompte de régularisation',
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
            AppIconButton(
              icon: RegIcons.close,
              tooltip: 'Fermer',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final line in statement.lines) ...[
          Text(line.label, style: theme.textTheme.titleSmall),
          Text(
            choices?.rubricLabel(line.rubric) ?? line.rubric,
            style: theme.textTheme.labelSmall,
          ),
          KeyValueRow(label: 'Montant du poste', value: line.itemAmount.text),
          KeyValueRow(
            label: 'Clé ${keyLabel(line)} · ${line.days} jours',
            value: line.share.text,
            tone: PillTone.success,
          ),
          Divider(height: 1, color: p.border),
        ],
        KeyValueRow(
          label: 'Quote-part du locataire',
          value: summary.shareTotal.text,
        ),
        KeyValueRow(
          label: 'Provisions appelées',
          value: '− ${summary.provisionsCalled.text}',
        ),
        KeyValueRow(
          label: minor < 0
              ? 'Solde à rendre au locataire'
              : minor == 0
              ? 'Solde'
              : 'Solde à régler',
          value: summary.balanceAbsolute.text,
          tone: balanceTone(minor),
        ),
        Text(
          'Les pièces justificatives sont tenues à disposition du locataire pendant 6 mois à compter de l’envoi du décompte.',
          style: theme.textTheme.labelSmall,
        ),
      ],
    );
  }
}
