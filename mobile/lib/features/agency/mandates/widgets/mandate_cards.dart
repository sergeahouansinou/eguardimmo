import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/status_pill.dart';
import '../models/mandant.dart';
import '../models/mandate.dart';
import '../models/mandate_enums.dart';

PillTone mandateTone(MandateStatus status) => switch (status) {
  MandateStatus.active => PillTone.success,
  MandateStatus.suspended => PillTone.warning,
  MandateStatus.draft => PillTone.info,
  MandateStatus.terminated || MandateStatus.expired => PillTone.neutral,
};

PillTone mandantTone(MandantState state) => switch (state) {
  MandantState.active => PillTone.success,
  MandantState.toRenew || MandantState.notice => PillTone.warning,
  MandantState.suspended => PillTone.warning,
  MandantState.draft => PillTone.info,
  MandantState.ended => PillTone.neutral,
};

String mandatePeriod(Mandate mandate) =>
    Formatters.dateRange(mandate.startsOn, mandate.endDate);

class const MandateStatusPills({super.key, required final Mandate mandate})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.xs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      StatusPill(
        label: mandate.status.label,
        tone: mandateTone(mandate.status),
      ),
      if (mandate.isArchived) const StatusPill(label: 'Archivé'),
      if (mandate.hasEndRequest)
        const StatusPill(label: 'Fin demandée', tone: PillTone.warning),
    ],
  );
}

class const MandateCard({
  super.key,
  required final Mandate mandate,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.palette.textMuted,
    );
    return InfoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MandateStatusPills(mandate: mandate),
          const SizedBox(height: AppSpacing.sm),
          Text(mandate.mandant.displayName, style: theme.textTheme.titleMedium),
          Text('${mandate.reference} · ${mandate.typeLabel}', style: muted),
          Text(mandatePeriod(mandate), style: muted),
          Text(
            [
              mandate.unitsText,
              if (mandate.terms case final terms?) terms.feeText,
            ].join(' · '),
            style: muted,
          ),
        ],
      ),
    );
  }
}

class const MandantCard({
  super.key,
  required final MandantRow row,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = context.palette;
    final muted = theme.textTheme.bodyMedium?.copyWith(color: p.textMuted);
    return InfoCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              StatusPill(label: row.state.label, tone: mandantTone(row.state)),
              if (row.debt case final debt? when !debt.isZero)
                StatusPill(
                  label: 'Impayés ${debt.text}',
                  tone: PillTone.danger,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(row.mandant.displayName, style: theme.textTheme.titleMedium),
          Text(
            '${row.mandant.typeText} · ${row.mainMandateReference}',
            style: muted,
          ),
          Text(
            '${row.unitCount} lot${row.unitCount > 1 ? 's' : ''} · loyers ${row.monthlyRent.text} par mois',
            style: muted,
          ),
          if (row.payable case final payable?)
            Text('À reverser ${payable.text}', style: muted),
        ],
      ),
    );
  }
}
