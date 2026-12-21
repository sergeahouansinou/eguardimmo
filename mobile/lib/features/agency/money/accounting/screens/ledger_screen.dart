import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/state_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../services/agency_service.dart';
import '../accounting_route_names.dart';
import '../models/account_ledger.dart';
import '../services/accounting_export_service.dart';
import '../services/accounting_service.dart';
import '../viewmodels/ledger_viewmodel.dart';
import '../widgets/account_picker_sheet.dart';
import '../widgets/export_sheet.dart';
import '../widgets/filter_row.dart';
import '../widgets/lease_picker_sheet.dart';
import '../widgets/ledger_statement.dart';
import '../widgets/ledger_summary_card.dart';
import '../widgets/party_picker_sheet.dart';
import '../widgets/period_sheet.dart';

class const LedgerScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LedgerViewModel>();
    final data = viewModel.state.dataOrNull;
    final ledger = data?.ledger;
    return SubPageScaffold(
      title: 'Grand livre',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: ledger == null
          ? null
          : AppIconButton(
              icon: Icons.ios_share_rounded,
              tooltip: 'Exporter le grand livre',
              onPressed: () =>
                  _export(context, viewModel, ledger, data!.currency!),
            ),
      body: RefreshIndicator(
        onRefresh: viewModel.refresh,
        child: AsyncBody<LedgerData>(
          state: viewModel.state,
          onRetry: viewModel.refresh,
          isEmpty: (data) => data.currency == null,
          emptyMessage: 'Aucune écriture comptable pour le moment. Elles apparaissent dès le premier appel de loyer ou encaissement.',
          builder: (context, data) =>
              _LedgerBody(viewModel: viewModel, data: data),
        ),
      ),
    );
  }

  static Future<void> _export(
    BuildContext context,
    LedgerViewModel viewModel,
    AccountLedger ledger,
    String currency,
  ) {
    final service = context.read<AccountingExportService>();
    final party = viewModel.party;
    return showExportSheet(
      context,
      title: 'Exporter le grand livre',
      summary:
          '${ledger.account.title} · $currency · ${rangeText(ledger.from, ledger.to)}'
          '${party == null ? '' : ' · ${party.displayName}'}',
      fileBase:
          'grand-livre-${Formatters.isoDate(ledger.from)}-${Formatters.isoDate(ledger.to)}',
      periodDays: ledger.to.difference(ledger.from).inDays,
      load: (format) => service.ledger(
        viewModel.organization,
        format: format,
        account: ledger.account.id,
        currency: currency,
        from: ledger.from,
        to: ledger.to,
        party: party?.id,
      ),
    );
  }
}

class const _LedgerBody({
  required final LedgerViewModel viewModel,
  required final LedgerData data,
}) extends StatelessWidget {
  Future<void> _pickAccount(BuildContext context) async {
    final account = await showAccountPicker(
      context,
      accounts: data.accounts,
      currency: data.currency!,
      selectedId: viewModel.accountId,
    );
    if (account != null) await viewModel.selectAccount(account);
  }

  Future<void> _pickPeriod(BuildContext context) async {
    final range = await showPeriodSheet(
      context,
      from: viewModel.from,
      to: viewModel.to,
    );
    if (range != null) await viewModel.setPeriod(range.from, range.to);
  }

  Future<void> _pickParty(BuildContext context) async {
    final account = viewModel.accountId;
    if (account == null) return;
    final choice = await showPartyPicker(
      context,
      service: context.read<AccountingService>(),
      organization: viewModel.organization,
      account: account,
      currency: data.currency!,
    );
    if (choice != null) await viewModel.selectParty(choice.party);
  }

  Future<void> _pickLease(BuildContext context) async {
    final lease = await showLeasePicker(
      context,
      service: context.read<AgencyService>(),
      organization: viewModel.organization,
    );
    if (lease == null || !context.mounted) return;
    await Navigator.pushNamed<Object?>(
      context,
      AccountingRoutes.leaseStatement,
      arguments: LeaseStatementArgs(
        lease: lease.id,
        currency: data.currency!,
        label: lease.tenantNames.isEmpty
            ? lease.reference
            : lease.tenantNames.join(', '),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ledger = data.ledger;
    final account = viewModel.selectedAccount;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.screenGutter),
          sliver: SliverList.list(
            children: [
              if (data.summary case final summary?) ...[
                LedgerSummaryCard(summary: summary),
                const SizedBox(height: AppSpacing.section),
              ],
              if (data.currencies.length > 1) ...[
                ChipRow(
                  children: [
                    for (final currency in data.currencies)
                      AppChoiceChip(
                        label: currency,
                        selected: currency == data.currency,
                        onSelected: () => viewModel.selectCurrency(currency),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              RuledGroup(
                children: [
                  FilterRow(
                    label: 'Compte',
                    value: account?.title ?? 'Choisir un compte',
                    onTap: () => _pickAccount(context),
                  ),
                  FilterRow(
                    label: 'Période',
                    value: rangeText(viewModel.from, viewModel.to),
                    onTap: () => _pickPeriod(context),
                  ),
                  if (account != null)
                    FilterRow(
                      label: 'Tiers',
                      value: viewModel.party?.displayName ?? 'Tous',
                      onTap: () => _pickParty(context),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ActionRow(
                alignment: WrapAlignment.start,
                children: [
                  AppButton(
                    label: 'Lignes et lettrage',
                    style: AppButtonStyle.ghost,
                    onPressed: account == null
                        ? null
                        : () => Navigator.pushNamed<Object?>(
                            context,
                            AccountingRoutes.lines,
                            arguments: LinesArgs(
                              account: account.id,
                              currency: data.currency,
                            ),
                          ),
                  ),
                  AppButton(
                    label: 'Situation d’un bail',
                    style: AppButtonStyle.ghost,
                    onPressed: () => _pickLease(context),
                  ),
                ],
              ),
              if (ledger == null)
                const SizedBox(
                  height: 220,
                  child: StateMessage(
                    message:
                        'Choisissez un compte pour afficher son grand livre.',
                  ),
                )
              else ...[
                const SizedBox(height: AppSpacing.md),
                _Totals(ledger: ledger),
              ],
            ],
          ),
        ),
        if (ledger != null) ...[
          if (ledger.lineCount == 0)
            const SliverToBoxAdapter(
              child: StateMessage(
                message: 'Aucune écriture sur ce compte pour cette période.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenGutter,
              ),
              sliver: LedgerStatement(
                ledger: ledger,
                onOpenLine: (line) => Navigator.pushNamed<Object?>(
                  context,
                  AccountingRoutes.entry,
                  arguments: ResourceArgs(line.entryId),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.huge)),
        ],
      ],
    );
  }
}

class const _Totals({required final AccountLedger ledger})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InfoCard(
    child: Column(
      children: [
        KeyValueRow(label: 'Solde d’ouverture', value: ledger.opening.text),
        KeyValueRow(label: 'Débit', value: ledger.debit.text),
        KeyValueRow(label: 'Crédit', value: ledger.credit.text),
        KeyValueRow(
          label: 'Solde de clôture',
          value: ledger.closing.text,
          emphasized: true,
        ),
      ],
    ),
  );
}
