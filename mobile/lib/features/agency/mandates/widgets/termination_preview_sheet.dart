import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/mandate_commands.dart';
import '../models/termination_preview.dart';
import '../viewmodels/mandants_viewmodels.dart';

/// Ce que la fin du mandat entraîne, calculé par le serveur ; rien n'est
/// envoyé tant que l'utilisateur n'a pas confirmé.
class const TerminationPreviewSheet({
  super.key,
  required final TerminationPreviewViewModel viewModel,
  required final TerminateCommand command,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final preview = viewModel.state.dataOrNull;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Clôture du mandat',
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 330,
              child: AsyncBody<TerminationPreview>(
                state: viewModel.state,
                onRetry: viewModel.load,
                builder: (context, data) => _Content(preview: data),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Confirmer la fin du mandat',
              style: AppButtonStyle.danger,
              expanded: true,
              onPressed: preview == null
                  ? null
                  : () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Revenir',
              style: AppButtonStyle.outline,
              expanded: true,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        );
      },
    );
  }
}

class const _Content({required final TerminationPreview preview})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final early = preview.effectiveOn.isBefore(preview.earliestEffectiveOn);
    return ListView(
      children: [
        if (early)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: InlineMessage(
              message:
                  'Le préavis de ${preview.noticeMonths} mois permet une fin au plus tôt le ${Formatters.dateLong(preview.earliestEffectiveOn)}.',
              tone: PillTone.warning,
            ),
          ),
        KeyValueRow(
          label: 'Préavis donné le',
          value: Formatters.dateLong(preview.noticeGivenOn),
        ),
        KeyValueRow(
          label: 'Fin effective le',
          value: Formatters.dateLong(preview.effectiveOn),
        ),
        KeyValueRow(
          label: 'Honoraires dus jusqu’au',
          value: Formatters.dateLong(preview.effectiveOn),
        ),
        if (preview.finalPayoutOn case final payout?)
          KeyValueRow(
            label: 'Dernier reversement',
            value: Formatters.dateLong(payout),
          ),
        if (preview.payable case final payable?)
          KeyValueRow(label: 'Montant à reverser', value: payable.text),
        KeyValueRow(
          label: 'Reversements en attente',
          value: '${preview.pendingPayouts}',
        ),
        KeyValueRow(
          label: 'Impayés des locataires',
          value: preview.overdue.text,
          tone: preview.overdue.isZero ? null : PillTone.danger,
        ),
        KeyValueRow(
          label: 'Dépôts de garantie détenus',
          value: preview.depositsHeld.text,
        ),
        for (final lease in preview.leases)
          KeyValueRow(
            label: '${lease.reference} · ${lease.tenants.join(', ')}',
            value: lease.overdue.isZero
                ? 'À jour'
                : 'Impayé ${lease.overdue.text}',
            tone: lease.overdue.isZero ? null : PillTone.danger,
          ),
      ],
    );
  }
}
