import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/nav_tile.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../banking_route_names.dart';
import '../models/bank_account.dart';
import '../viewmodels/accounts_viewmodels.dart';
import '../widgets/banking_common.dart';
import '../widgets/banking_overview_card.dart';

class const BankAccountsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BankAccountsViewModel>();
    final canWrite = canWriteDomain(context, MoneyDomain.bankingAccounts);
    return SubPageScaffold(
      title: 'Comptes bancaires',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: canWrite
          ? AppButton(
              label: 'Ajouter',
              style: AppButtonStyle.ghost,
              onPressed: () => Navigator.pushNamed<Object?>(
                context,
                BankingRoutes.accountForm,
                arguments: const AccountFormArgs(AccountFormMode.create),
              ).then((_) => viewModel.load()),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: viewModel.load,
        child: AsyncBody<BankingHome>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, home) =>
              _Content(home: home, viewModel: viewModel),
        ),
      ),
    );
  }
}

class const _Content({
  required final BankingHome home,
  required final BankAccountsViewModel viewModel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    void open(String route, [Object? arguments]) =>
        Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        BankingOverviewCard(
          overview: home.overview,
          accounts: home.accounts,
          selectedId: viewModel.selectedId,
          onSelect: viewModel.select,
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Comptes'),
        if (home.accounts.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'Aucun compte bancaire n’est suivi.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          RuledGroup(
            children: [
              for (final account in home.accounts)
                _AccountRow(
                  account: account,
                  onTap: () =>
                      open(BankingRoutes.account, ResourceArgs(account.id)),
                ),
            ],
          ),
        const SizedBox(height: AppSpacing.xl),
        const SectionLabel(title: 'Suivi'),
        RuledGroup(
          children: [
            NavTile(
              icon: Icons.swap_horiz_rounded,
              title: 'Transactions',
              subtitle: 'Lignes à pointer avec les écritures',
              onTap: () => open(MoneyRoutes.bankLines),
            ),
            NavTile(
              icon: Icons.description_outlined,
              title: 'Relevés importés',
              subtitle: 'Fichiers reçus de la banque',
              onTap: () => open(BankingRoutes.statements),
            ),
            NavTile(
              icon: Icons.fact_check_outlined,
              title: 'Rapprochements',
              subtitle: 'États mensuels à valider',
              onTap: () => open(MoneyRoutes.reconciliations),
            ),
            NavTile(
              icon: Icons.rule_rounded,
              title: 'Règles de rapprochement',
              subtitle: 'Propositions automatiques',
              onTap: () => open(BankingRoutes.rules),
            ),
          ],
        ),
      ],
    );
  }
}

class const _AccountRow({
  required final BankAccount account,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RegisterRow(
    title: account.label,
    subtitle: [?account.bankName, account.maskedIdentifier].join(' · '),
    status: StatusPill(
      label: account.closed ? 'Clôturé' : account.ledgerRole.label,
      tone: account.closed ? PillTone.neutral : PillTone.info,
    ),
    note: account.lastReconciledOn == null
        ? null
        : 'Rapproché le ${dayText(account.lastReconciledOn!)}',
    onTap: onTap,
  );
}
