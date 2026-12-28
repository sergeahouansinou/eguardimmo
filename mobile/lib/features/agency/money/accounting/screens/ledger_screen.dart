import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/ruled.dart';
import '../../../../../core/widgets/state_message.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../display/ledger_format.dart';
import '../models/ledger_row.dart';
import '../models/ledger_view.dart';
import '../services/accounting_export_service.dart';
import '../services/accounting_service.dart';
import '../viewmodels/ledger_viewmodel.dart';
import '../widgets/ledger_entry_row.dart';
import '../widgets/ledger_export_sheet.dart';
import '../widgets/ledger_filter_button.dart';
import '../widgets/ledger_filter_sheet.dart';
import '../widgets/ledger_help_sheet.dart';
import '../widgets/ledger_line_sheet.dart';
import '../widgets/ledger_summary_strip.dart';
import '../widgets/ledger_tenant_sheet.dart';
import '../widgets/ledger_text_action.dart';

class const LedgerScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LedgerViewModel>();
    final data = viewModel.state.dataOrNull;
    final canExport = data?.account != null && data?.currency != null;
    return SubPageScaffold(
      title: 'Grand livre',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: Icons.help_outline_rounded,
            tooltip: 'Comprendre les codes',
            onPressed: () => showLedgerHelpSheet(context),
          ),
          AppIconButton(
            icon: Icons.ios_share_rounded,
            tooltip: 'Exporter',
            onPressed: canExport ? () => _export(context, viewModel) : null,
          ),
        ],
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
  ) async {
    final data = viewModel.state.dataOrNull;
    final account = data?.account;
    final currency = data?.currency;
    if (account == null || currency == null) return;
    final options = viewModel.options;
    final service = context.read<AccountingExportService>();
    final message = await showLedgerExportSheet(
      context,
      summary:
          '${ledgerPeriodLabel(options)} · ${_tenantName(viewModel, account.role)}',
      fileBase:
          'grand-livre-${Formatters.isoDate(options.from)}-${Formatters.isoDate(options.to)}',
      periodDays: options.periodDays,
      load: (format) => service.ledger(
        viewModel.organization,
        format: format,
        account: account.id,
        currency: currency,
        from: options.from,
        to: options.to,
        party: viewModel.party?.id,
      ),
    );
    if (message != null && context.mounted) _announce(context, message);
  }

  static String _tenantName(LedgerViewModel viewModel, String role) =>
      viewModel.party?.displayName ??
      (role == LedgerViewModel.preferredRole
          ? 'Tous les locataires'
          : 'Tous les tiers');

  static void _announce(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
}

class const _LedgerBody({
  required final LedgerViewModel viewModel,
  required final LedgerData data,
}) extends StatelessWidget {
  Future<void> _pickTenant(BuildContext context) async {
    final account = data.account;
    final currency = data.currency;
    if (account == null || currency == null) return;
    final choice = await showLedgerTenantSheet(
      context,
      service: context.read<AccountingService>(),
      organization: viewModel.organization,
      account: account.id,
      currency: currency,
      selected: viewModel.party,
      tenants: account.role == LedgerViewModel.preferredRole,
    );
    if (choice != null) await viewModel.selectParty(choice.party);
  }

  Future<void> _filter(BuildContext context) async {
    final next = await showLedgerFilterSheet(
      context,
      options: viewModel.options,
      defaults: viewModel.defaults,
      chargesAvailable: viewModel.chargesAvailable,
    );
    if (next != null) await viewModel.apply(next);
  }

  Future<void> _open(BuildContext context, LedgerRow row) async {
    final copied = await showLedgerLineSheet(
      context,
      row: row,
      onCopy: (reference) => Clipboard.setData(ClipboardData(text: reference)),
    );
    if (copied == true && context.mounted) {
      LedgerScreen._announce(context, 'Référence copiée');
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = viewModel.view;
    final account = data.account;
    final tenants = account?.role == LedgerViewModel.preferredRole;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.md,
            AppSpacing.screenGutter,
            0,
          ),
          sliver: SliverList.list(
            children: [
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
              LedgerFilterButton(
                icon: Icons.person_outline_rounded,
                title:
                    viewModel.party?.displayName ??
                    (tenants ? 'Tous les locataires' : 'Tous les tiers'),
                semanticLabel: 'Choisir un locataire',
                trailing: Icons.expand_more_rounded,
                onTap: account == null ? () {} : () => _pickTenant(context),
              ),
              const SizedBox(height: AppSpacing.sm),
              LedgerFilterButton(
                icon: Icons.event_outlined,
                title: 'Filtres de période',
                detail: ledgerPeriodLabel(viewModel.options),
                trailing: Icons.chevron_right_rounded,
                onTap: () => _filter(context),
              ),
              if (view != null) ...[
                const SizedBox(height: AppSpacing.md),
                LedgerSummaryStrip(view: view),
                const SizedBox(height: AppSpacing.md),
                _SectionHeader(viewModel: viewModel, count: view.rows.length),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
        ..._rows(context, view, account != null),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.huge)),
      ],
    );
  }

  List<Widget> _rows(BuildContext context, LedgerView? view, bool hasAccount) {
    if (!hasAccount || view == null) {
      return const [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 260,
            child: StateMessage(
              message: 'Aucun compte à afficher pour cette devise.',
            ),
          ),
        ),
      ];
    }
    if (view.rows.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 320,
            child: StateMessage(
              icon: Icons.menu_book_outlined,
              title: 'Aucune écriture sur cette période',
              message:
                  'Choisissez un autre locataire ou élargissez la période.',
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenGutter,
        ),
        sliver: SliverList.builder(
          itemCount: view.rows.length,
          itemBuilder: (context, index) => RuledItem(
            position: RuledPosition.of(index, view.rows.length),
            child: LedgerEntryRow(
              row: view.rows[index],
              onTap: () => _open(context, view.rows[index]),
            ),
          ),
        ),
      ),
    ];
  }
}

class const _SectionHeader({
  required final LedgerViewModel viewModel,
  required final int count,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            ledgerCount(count),
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ),
      Flexible(
        child: LedgerTextAction(
          icon: Icons.swap_vert_rounded,
          label: viewModel.newestFirst ? 'Plus récentes' : 'Plus anciennes',
          onPressed: viewModel.toggleOrder,
        ),
      ),
    ],
  );
}
