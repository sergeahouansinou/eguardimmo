import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/info_card.dart';
import '../../../../core/widgets/key_value_row.dart';
import '../../../../core/widgets/ruled.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../models/aged_balance.dart';
import '../models/debt_row.dart';
import '../viewmodels/recovery_viewmodels.dart';
import '../widgets/debt_widgets.dart';

/// Balance âgée : le reste dû par tranche de retard, puis par bail.
class const AgedBalanceScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<AgedBalanceViewModel>();
    return SubPageScaffold(
      title: 'Balance âgée',
      fallbackRoute: RouteName.agencyRecoveryHome,
      body: AsyncBody<AgedBalance>(
        state: viewModel.state,
        onRetry: viewModel.load,
        isEmpty: (balance) => balance.rows.isEmpty,
        emptyMessage: 'Aucun impayé : la balance âgée est vide.',
        builder: (context, balance) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              InfoCard(
                child: Column(
                  children: [
                    KeyValueRow(
                      label: 'Arrêtée au',
                      value: Formatters.dateLong(balance.asOf),
                    ),
                    KeyValueRow(
                      label: 'Total échu',
                      value: balance.total.text,
                      emphasized: true,
                    ),
                    AgeBucketRows(buckets: balance.buckets),
                    KeyValueRow(label: 'Non échu', value: balance.notDue.text),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionLabel(title: 'Baux en retard (${balance.rows.length})'),
              RuledColumn(
                children: [
                  for (final row in balance.rows)
                    _BalanceRow(row: row, buckets: balance.buckets),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _BalanceRow({
  required final AgedBalanceRow row,
  required final List<AgeBucket> buckets,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: context.palette.textMuted,
    );
    return InfoCard(
      onTap: () => Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyTenant,
        arguments: ResourceArgs(row.partyId, tab: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(row.partyName, style: theme.textTheme.labelLarge),
              ),
              Text(row.outstanding.text, style: theme.textTheme.labelLarge),
            ],
          ),
          Text(
            [
              row.leaseReference,
              ?row.unitLabel,
              daysLate(row.daysOverdue),
              if (row.caseNumber case final number?) 'Dossier $number',
            ].join(' · '),
            style: muted,
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.md,
            children: [
              for (final bucket in buckets)
                if (row.buckets[bucket.key] case final amount?
                    when !amount.isZero)
                  Text('${bucket.label} : ${amount.text}', style: muted),
            ],
          ),
        ],
      ),
    );
  }
}
