import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/skeleton.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_layout.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/payout_entry.dart';
import '../viewmodels/payouts_viewmodel.dart';
import '../widgets/finance_kit.dart';
import '../widgets/payout_account_sheet.dart';
import '../widgets/payout_card.dart';
import '../widgets/payout_summary.dart';

/// Écran 203 : virements reçus de l'agence et compte de versement.
class const OwnerPayoutsScreen({super.key}) extends StatelessWidget {
  void _openAccount(BuildContext context, PayoutsViewModel viewModel) {
    final email = context.read<SessionViewModel>().user?.email;
    showPayoutAccountSheet(context, viewModel, email: email);
  }

  void _open(BuildContext context, PayoutEntry entry) => RouterManager.go(
    Navigator.of(context),
    RouteName.ownerPayout,
    arguments: ResourceArgs(entry.id),
  );

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PayoutsViewModel>();
    final board = viewModel.board;
    return FinanceRoot(
      subtitle: 'Espace propriétaire',
      title: 'Virements',
      actionIcon: SpIcons.pay,
      actionLabel: 'Compte de versement',
      onAction: board?.account == null
          ? null
          : () => _openAccount(context, viewModel),
      titleAction: StatusSelect<PayoutFilter>(
        label: 'Filtrer par statut',
        selected: viewModel.filter,
        neutral: PayoutFilter.all,
        onSelected: viewModel.setFilter,
        options: [
          for (final filter in PayoutFilter.values)
            StatusOption(
              value: filter,
              label: filter.label,
              count: viewModel.countOf(filter),
            ),
        ],
      ),
      body: AsyncBody<PayoutsBoard>(
        skeleton: SkeletonKind.list,
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) {
          final visible = viewModel.visible;
          final account = data.account;
          final paid = viewModel.paid;
          return SpScroll(
            top: 0,
            gap: 12,
            onRefresh: viewModel.load,
            children: [
              NextPayoutCard(next: data.next),
              if (account != null)
                PayoutAccountCard(
                  account: account,
                  onTap: () => _openAccount(context, viewModel),
                ),
              if (data.entries.isNotEmpty)
                PayoutStatsCard(count: paid.length, total: viewModel.totalPaid),
              if (visible.isEmpty)
                SpEmpty(
                  icon: FinanceIcons.transfer,
                  title: 'Aucun virement',
                  message: data.entries.isEmpty
                      ? 'L’agence n’a pas encore émis de virement.'
                      : 'Aucun virement ne correspond à ce filtre.',
                )
              else
                RegGroup(
                  children: [
                    for (final entry in visible)
                      PayoutCard(
                        key: ValueKey(entry.id),
                        entry: entry,
                        onOpen: () => _open(context, entry),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
