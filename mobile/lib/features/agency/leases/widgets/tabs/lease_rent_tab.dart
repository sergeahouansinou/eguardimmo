import 'package:flutter/material.dart';

import '../../../../../core/theme/app_palette.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/timeline.dart';
import '../../models/lease_action_args.dart';
import '../../models/lease_detail.dart';
import '../../models/lease_enums.dart';

typedef LeaseActionOpener = void Function(LeaseActionKind kind);

class const LeaseRentTab({
  super.key,
  required final LeaseView view,
  required final bool canWrite,
  required final LeaseActionOpener onAction,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lease = view.lease;
    final history = [...view.history]
      ..sort((a, b) {
        final byDate = b.validFrom.compareTo(a.validFrom);
        return byDate != 0
            ? byDate
            : a.component.name.compareTo(b.component.name);
      });
    final mutable = canWrite && lease.canOperate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel(title: 'Composantes en vigueur'),
        if (lease.terms.isEmpty)
          Text(
            'Aucune composante de loyer n’est en vigueur.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          RuledGroup(
            children: [
              for (final term in lease.terms)
                RegisterRow(
                  title: term.component.name,
                  amount: term.amount.text,
                  subtitle: [
                    'Depuis le ${Formatters.dateLong(term.validFrom)}',
                    if (term.indexed) 'Indexé',
                    if (term.component.isDeposit)
                      'Non modifiable après la signature',
                  ].join(' · '),
                ),
            ],
          ),
        if (mutable) ...[
          const SizedBox(height: AppSpacing.md),
          InlineMessage(
            message:
                'Prochaine révision par indice possible à partir du ${Formatters.dateLong(view.nextRevisionOn)}.',
            tone: PillTone.info,
          ),
          const SizedBox(height: AppSpacing.sm),
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              TextButton(
                onPressed: () => onAction(LeaseActionKind.revision),
                child: const Text('Réviser le loyer'),
              ),
              TextButton(
                onPressed: () => onAction(LeaseActionKind.amendment),
                child: const Text('Avenant'),
              ),
              TextButton(
                onPressed: () => onAction(LeaseActionKind.correction),
                child: const Text('Corriger un montant'),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Historique'),
        if (history.isEmpty)
          Text(
            'Aucun historique de composante.',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          Timeline(
            entries: [
              for (final term in history)
                TimelineEntry(
                  title: term.component.name,
                  trailing: term.amount.text,
                  meta: [
                    term.endDate == null
                        ? 'Depuis le ${Formatters.dateLong(term.validFrom)}'
                        : 'Du ${Formatters.dateLong(term.validFrom)} au ${Formatters.dateLong(term.endDate!)}',
                    term.reason.label,
                  ].join(' · '),
                  tone: term.inForce ? PillTone.success : PillTone.neutral,
                  upcoming: !term.inForce && term.endDate == null,
                  icon: switch (term.reason) {
                    TermReason.initial => Icons.flag_outlined,
                    TermReason.revision => Icons.trending_up_rounded,
                    TermReason.amendment => Icons.edit_note_rounded,
                    TermReason.renewal => Icons.autorenew_rounded,
                    TermReason.correction => Icons.build_outlined,
                  },
                ),
            ],
          ),
        if (lease.deposit == null && !lease.isDraft) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'Aucun dépôt de garantie enregistré.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.palette.textMuted),
          ),
        ],
      ],
    );
  }
}
