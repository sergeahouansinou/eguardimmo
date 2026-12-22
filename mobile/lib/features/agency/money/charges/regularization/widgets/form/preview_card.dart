import 'package:flutter/material.dart';

import '../../../../../../../core/theme/app_palette.dart';
import '../../../../../../../core/theme/app_spacing.dart';
import '../../../../../../../core/widgets/inline_message.dart';
import '../../../../../../../core/widgets/status_pill.dart';
import '../../models/regularization_preview.dart';
import '../list/regularization_row.dart';
import '../shared/reg_section_title.dart';

String _explanation(int minor) => minor > 0
    ? 'Le locataire doit un complément, réglé par une échéance séparée (quittance).'
    : minor < 0
    ? 'L’agence doit un remboursement au locataire (avoir).'
    : 'Aucun montant à régulariser.';

/// Aperçu du bail dans l'exercice calculé par le serveur.
class const PreviewCard({
  super.key,
  required final RegularizationPreview preview,
  required final VoidCallback onEditItems,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final statement = preview.statement;
    if (statement == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const RegSectionTitle('Aperçu'),
          InlineMessage(
            tone: PillTone.warning,
            message:
                preview.excluded?.label ??
                'Ce bail n’a pas de décompte sur cette période.',
          ),
        ],
      );
    }
    final minor = statement.balance.minor;
    final tone = balanceTone(minor);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        RegSectionTitle(
          'Aperçu',
          trailing: StatusPill(label: balanceKindLabel(minor), tone: tone),
        ),
        if (!preview.hasItems) ...[
          const InlineMessage(
            tone: PillTone.warning,
            message: 'Aucun poste de charges n’est saisi pour cet exercice : les charges réelles sont à zéro. Saisissez les postes avant d’émettre.',
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onEditItems,
              child: const Text('Saisir les postes'),
            ),
          ),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Expanded(
              child: _Figure(
                label: 'Provisions',
                value: statement.provisionsCalled.text,
              ),
            ),
            Expanded(
              child: _Figure(
                label: 'Charges réelles',
                value: statement.shareTotal.text,
              ),
            ),
            Expanded(
              child: _Figure(
                label: 'Solde',
                value: statement.balanceAbsolute.text,
                valueColor: tone.color(p),
              ),
            ),
          ],
        ),
        Text(_explanation(minor), style: theme.textTheme.bodySmall),
        Divider(height: 1, color: p.border),
        Text(
          '${statement.occupiedDays} jours d’occupation · nouvelle provision suggérée ${statement.suggestedMonthlyProvision.text} par mois',
          style: theme.textTheme.labelSmall,
        ),
      ],
    );
  }
}

class const _Figure({
  required final String label,
  required final String value,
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
          Text(label, style: theme.textTheme.labelSmall),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(color: valueColor),
          ),
        ],
      ),
    );
  }
}
