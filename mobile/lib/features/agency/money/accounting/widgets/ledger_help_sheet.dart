import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/app_sheet.dart';
import '../../../../../core/widgets/ruled.dart';
import '../display/ledger_format.dart';
import '../models/accounting_labels.dart';

Future<void> showLedgerHelpSheet(BuildContext context) =>
    showAppSheet<void>(context, builder: (_) => const _HelpContent());

class const _HelpContent() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final body = theme.textTheme.bodyMedium?.copyWith(color: p.textMuted);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              Icons.help_outline_rounded,
              size: AppSpacing.icon,
              color: p.link,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  'Comprendre le grand livre',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            AppIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Fermer',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Journal comptable', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Le badge indique le journal où l’écriture est enregistrée.',
          style: body,
        ),
        const SizedBox(height: AppSpacing.sm),
        RuledGroup(
          children: [
            for (final journal in ledgerJournalHelp)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 118,
                      child: Text(
                        AccountingLabels.journal(journal.key),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: p.link,
                        ),
                      ),
                    ),
                    Expanded(child: Text(journal.help, style: body)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Type d’écriture', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Appel : somme facturée · Paiement : somme reçue · Extourne : annulation d’une écriture · Charge : dépense · Frais : frais de recouvrement.',
          style: body,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Débit, crédit et solde', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Le débit augmente le solde dû par le locataire ; le crédit le réduit. Le solde est calculé après chaque écriture.',
          style: body,
        ),
      ],
    );
  }
}
