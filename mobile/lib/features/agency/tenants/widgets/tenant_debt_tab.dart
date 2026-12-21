import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/action_row.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/timeline.dart';
import '../../recovery/models/debt_row.dart';
import '../../recovery/models/debtor_account.dart';
import '../../recovery/widgets/debt_widgets.dart';
import '../../recovery/widgets/receivable_picker.dart';

class const TenantDebtTab({
  super.key,
  required final DebtorAccount? account,
  required final bool canWrite,
  required final bool busy,
  required final ValueChanged<DebtRow> onRemind,
  required final ValueChanged<DebtRow> onOpenCase,
  required final ValueChanged<DebtRow> onStartCase,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final account = this.account;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    if (account == null) {
      return Text(
        'Aucune dette : ce locataire n’a pas de bail.',
        style: theme.textTheme.bodyMedium,
      );
    }
    final indebted = [
      for (final lease in account.leases)
        if (!lease.row.outstanding.isZero) lease,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InfoCard(
          child: Column(
            children: [
              KeyValueRow(
                label: 'Solde dû',
                value: account.balanceDue.text,
                emphasized: true,
                tone: account.inDebt ? PillTone.danger : PillTone.success,
              ),
              if (account.daysOverdue case final days? when account.inDebt)
                KeyValueRow(label: 'Retard', value: daysLate(days)),
              KeyValueRow(
                label: 'Payé à l’heure',
                value: '${account.onTime.onTime} sur ${account.onTime.total}',
              ),
              if (account.lastPayment case final last?)
                KeyValueRow(
                  label: 'Dernier paiement',
                  value:
                      '${Formatters.dateLong(last.receivedOn)}${last.amount == null ? '' : ' · ${last.amount!.text}'}',
                ),
              if (account.nextInstallment case final next?)
                KeyValueRow(
                  label: 'Prochaine échéance',
                  value:
                      '${Formatters.dateLong(next.dueDate)}${next.amount == null ? '' : ' · ${next.amount!.text}'}',
                ),
            ],
          ),
        ),
        if (!account.hasAccount)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              'Ce locataire n’a pas de compte : la relance par notification est impossible. '
              'Invitez-le depuis l’onglet Aperçu.',
              style: muted,
            ),
          ),
        if (indebted.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.lg),
            child: Text(
              'Aucun impayé. Le compte est à jour.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        for (final lease in indebted) ...[
          const SizedBox(height: AppSpacing.lg),
          SectionLabel(
            title:
                '${lease.row.leaseReference} · ${lease.row.outstanding.text}',
          ),
          RuledColumn(
            children: [
              for (final receivable in lease.receivables)
                CompactRow(
                  title: receivableTitle(receivable),
                  subtitle:
                      'Échéance ${Formatters.dateLong(receivable.dueDate)} · ${daysLate(receivable.daysOverdue)}',
                  trailing: receivable.outstanding.text,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(reminderText(lease.row), style: muted),
          if (lease.row.nextStep case final step?)
            Text('Prochaine étape : ${step.label}', style: muted),
          if (canWrite)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: ActionRow(
                alignment: WrapAlignment.start,
                children: [
                  if (lease.row.recoveryCase == null) ...[
                    AppButton(
                      label: 'Relancer',
                      style: AppButtonStyle.outline,
                      loading: busy,
                      onPressed: account.hasAccount
                          ? () => onRemind(lease.row)
                          : null,
                    ),
                    AppButton(
                      label: 'Ouvrir un dossier',
                      style: AppButtonStyle.outline,
                      onPressed: () => onStartCase(lease.row),
                    ),
                  ] else
                    AppButton(
                      label: 'Dossier ${lease.row.recoveryCase!.number}',
                      style: AppButtonStyle.outline,
                      onPressed: () => onOpenCase(lease.row),
                    ),
                ],
              ),
            ),
          if (lease.timeline.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const SectionLabel(title: 'Relances et diligences'),
            Timeline(entries: debtTimeline(context, lease.timeline)),
          ],
        ],
      ],
    );
  }
}
