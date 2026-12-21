import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_choice_chip.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../money_route_names.dart';
import '../accounting_route_names.dart';
import '../models/accounting_labels.dart';
import '../services/accounting_export_service.dart';
import '../viewmodels/trial_balance_viewmodel.dart';
import '../widgets/export_sheet.dart';
import '../widgets/filter_row.dart';
import '../widgets/period_sheet.dart';

class const TrialBalanceScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TrialBalanceViewModel>();
    final display = context.read<ListDisplayController<BalanceRow>>();
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: 'Balance',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: data == null || data.currency == null
          ? null
          : AppIconButton(
              icon: Icons.ios_share_rounded,
              tooltip: 'Exporter la balance',
              onPressed: () => _export(context, viewModel, data.currency!),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.md,
              AppSpacing.screenGutter,
              0,
            ),
            child: _Controls(viewModel: viewModel, data: data),
          ),
          Expanded(
            child: DisplayListView<BalanceRow>(
              controller: display,
              state: viewModel.state.map((data) => data.rows),
              onRefresh: viewModel.load,
              emptyMessage: 'Aucun mouvement sur cette période : choisissez une autre période.',
              header: [
                if (data?.totalDebit != null && data!.rows.isNotEmpty)
                  InfoCard(
                    child: Column(
                      children: [
                        KeyValueRow(
                          label: 'Total débit',
                          value: data.totalDebit!.text,
                        ),
                        KeyValueRow(
                          label: 'Total crédit',
                          value: data.totalCredit!.text,
                        ),
                      ],
                    ),
                  ),
              ],
              itemBuilder: (context, row, mode) =>
                  _row(context, row, mode, data),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    BuildContext context,
    BalanceRow row,
    DisplayMode mode,
    TrialBalance? data,
  ) {
    void open() => Navigator.pushNamed<Object?>(
      context,
      MoneyRoutes.ledger,
      arguments: LedgerArgs(account: row.account.id, currency: data?.currency),
    );
    final movement = row.movement;
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: row.account.title,
        trailing: movement.closing.text,
        onTap: open,
      );
    }
    return RegisterRow(
      title: row.account.title,
      amount: movement.closing.text,
      subtitle:
          '${AccountingLabels.accountRole(row.account.role)} · sens normal '
          '${AccountingLabels.side(row.account.normalSide).toLowerCase()}',
      note:
          'Ouverture ${movement.opening.text} · Débit ${movement.debit.text} · Crédit ${movement.credit.text}',
      onTap: open,
    );
  }

  static Future<void> _export(
    BuildContext context,
    TrialBalanceViewModel viewModel,
    String currency,
  ) {
    final service = context.read<AccountingExportService>();
    return showExportSheet(
      context,
      title: 'Exporter la balance',
      summary: '$currency · ${rangeText(viewModel.from, viewModel.to)}',
      fileBase:
          'balance-${Formatters.isoDate(viewModel.from)}-${Formatters.isoDate(viewModel.to)}',
      periodDays: viewModel.to.difference(viewModel.from).inDays,
      load: (format) => service.trialBalance(
        viewModel.organization,
        format: format,
        currency: currency,
        from: viewModel.from,
        to: viewModel.to,
      ),
    );
  }
}

class const _Controls({
  required final TrialBalanceViewModel viewModel,
  required final TrialBalance? data,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final currencies = data?.currencies ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterRow(
          label: 'Période',
          value: rangeText(viewModel.from, viewModel.to),
          onTap: () async {
            final range = await showPeriodSheet(
              context,
              from: viewModel.from,
              to: viewModel.to,
            );
            if (range != null) await viewModel.setPeriod(range.from, range.to);
          },
        ),
        if (currencies.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          ChipRow(
            children: [
              for (final currency in currencies)
                AppChoiceChip(
                  label: currency,
                  selected: currency == data?.currency,
                  onSelected: () => viewModel.selectCurrency(currency),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
