import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../models/case_detail.dart';
import 'framed.dart';
import 'recovery_style.dart';

class const CaseHeaderCard({super.key, required final CaseDetail detail})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final item = detail.recoveryCase;
    final status = detailStatusBadge(item.status);
    final reason = item.statusReason;
    final facts = <(String, String)>[
      ('Locataire', item.debtorName ?? 'Non renseigné'),
      ('Bail', item.leaseReference ?? 'Non renseigné'),
      ('Ouvert le', recoveryDay(item.openedOn)),
      if (!item.status.isActive && item.closedOn != null)
        ('Fermé le', recoveryDay(item.closedOn!)),
      if (!item.status.isActive && reason != null && reason.isNotEmpty)
        ('Motif', reason),
    ];
    return FramedBox(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  item.number,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    if (status != null) ...[
                      BadgeText(label: status.label, tone: status.tone),
                      Text(
                        '·',
                        style: RecoveryText.muted(
                          context,
                        ).copyWith(color: p.textSubtle.withValues(alpha: .6)),
                      ),
                    ],
                    BadgeText(
                      label: detail.phase.label,
                      tone: phaseTone(detail.phase),
                    ),
                  ],
                ),
              ],
            ),
          ),
          for (final (label, value) in facts) _Fact(label: label, value: value),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Figure(
                label: 'Total dû',
                value: item.outstanding.text,
                color: p.onDangerSoft,
              ),
              _Figure(label: 'Créances', value: '${item.itemsCount}'),
              _Figure(label: 'Actions', value: '${detail.acts.length}'),
            ],
          ),
        ],
      ),
    );
  }
}

class const _Fact({required final String label, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: MergeSemantics(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                label,
                style: theme.textTheme.titleSmall!.copyWith(
                  color: p.textSubtle,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Figure({
  required final String label,
  required final String value,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: RecoveryText.faint(context)),
        Text(
          value,
          style: RecoveryText.figures(
            Theme.of(context).textTheme.labelLarge!
                .copyWith(fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ],
    ),
  );
}
