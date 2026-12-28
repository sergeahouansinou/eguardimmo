import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../forms/select_field.dart';
import '../../money_route_names.dart';
import '../accounting_route_names.dart';
import '../models/journal_line.dart';
import '../models/lease_movements.dart';
import '../models/line_filters.dart';
import '../services/accounting_export_service.dart';
import '../viewmodels/lease_statement_viewmodel.dart';
import '../widgets/export_sheet.dart';
import '../widgets/filter_row.dart';
import '../widgets/line_tiles.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/period_sheet.dart';

class const LeaseStatementScreen({super.key, final String? label})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaseStatementViewModel>();
    final display = context.read<ListDisplayController<JournalLine>>();
    final data = viewModel.state.dataOrNull;
    return SubPageScaffold(
      title: label ?? 'Situation du bail',
      fallbackRoute: MoneyRoutes.ledger,
      action: AppIconButton(
        icon: Icons.ios_share_rounded,
        tooltip: 'Exporter la situation du bail',
        onPressed: data == null ? null : () => _export(context, viewModel),
      ),
      footer: viewModel.hasMore
          ? LoadMoreFooter(
              hasMore: true,
              loading: viewModel.loadingMore,
              failure: viewModel.moreFailure,
              onLoadMore: viewModel.loadMore,
            )
          : null,
      body: DisplayListView<JournalLine>(
        controller: display,
        state: viewModel.state.map((data) => data.lines),
        onRefresh: viewModel.load,
        emptyMessage: 'Aucun mouvement sur ce bail pour ces critères.',
        header: [
          if (data != null) _Summary(summary: data.summary),
          _Controls(viewModel: viewModel),
          if (data != null) _Totals(data: data),
        ],
        itemBuilder: (context, line, mode) => JournalLineTile(
          line: line,
          mode: mode,
          showBalance: true,
          onTap: () => Navigator.pushNamed<Object?>(
            context,
            AccountingRoutes.entry,
            arguments: ResourceArgs(line.entryId),
          ),
        ),
      ),
    );
  }

  Future<void> _export(
    BuildContext context,
    LeaseStatementViewModel viewModel,
  ) {
    final service = context.read<AccountingExportService>();
    return showExportSheet(
      context,
      title: 'Exporter la situation du bail',
      summary:
          '${viewModel.currency} · ${rangeText(viewModel.from, viewModel.to)}',
      fileBase:
          'situation-bail-${Formatters.isoDate(viewModel.from)}-${Formatters.isoDate(viewModel.to)}',
      periodDays: viewModel.to.difference(viewModel.from).inDays,
      load: (format) => service.leaseStatement(
        viewModel.organization,
        viewModel.lease,
        format: format,
        currency: viewModel.currency,
        from: viewModel.from,
        to: viewModel.to,
      ),
    );
  }
}

class const _Summary({required final LeaseSummary summary})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final last = summary.lastPaymentOn;
    return InfoCard(
      child: Column(
        children: [
          KeyValueRow(
            label: 'Solde à ce jour',
            value: summary.balance.text,
            emphasized: true,
          ),
          KeyValueRow(label: 'Appelé', value: summary.called.text),
          KeyValueRow(label: 'Payé', value: summary.paid.text),
          KeyValueRow(
            label: 'Dépôt de garantie détenu',
            value: summary.depositHeld.text,
          ),
          KeyValueRow(
            label: 'Dernier paiement',
            value: last == null ? 'Aucun' : Formatters.dateLong(last),
          ),
        ],
      ),
    );
  }
}

class const _Totals({required final LeaseMovements data})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InfoCard(
    child: Column(
      children: [
        KeyValueRow(label: 'Solde d’ouverture', value: data.opening.text),
        KeyValueRow(label: 'Débit', value: data.debit.text),
        KeyValueRow(label: 'Crédit', value: data.credit.text),
        KeyValueRow(
          label: 'Solde de clôture',
          value: data.closing.text,
          emphasized: true,
        ),
      ],
    ),
  );
}

class const _Controls({required final LeaseStatementViewModel viewModel})
    extends StatelessWidget {
  Future<void> _apply(
    LeaseStatementViewModel viewModel, {
    DateTime? from,
    DateTime? to,
    SideFilter? side,
    bool clearSide = false,
    Lettering? lettering,
  }) => viewModel.apply(
    from: from ?? viewModel.from,
    to: to ?? viewModel.to,
    side: clearSide ? null : side ?? viewModel.side,
    lettering: lettering ?? viewModel.lettering,
    query: viewModel.query,
  );

  @override
  Widget build(BuildContext context) => Column(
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
          if (range != null) {
            await _apply(viewModel, from: range.from, to: range.to);
          }
        },
      ),
      const SizedBox(height: AppSpacing.sm),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Expanded(
            child: SelectField<SideFilter?>(
              label: 'Sens',
              value: viewModel.side,
              onChanged: (side) => side == null
                  ? _apply(viewModel, clearSide: true)
                  : _apply(viewModel, side: side),
              options: [
                const SelectOption(value: null, label: 'Débit et crédit'),
                for (final side in SideFilter.values)
                  SelectOption(value: side, label: side.label),
              ],
            ),
          ),
          Expanded(
            child: SelectField<Lettering>(
              label: 'Lettrage',
              value: viewModel.lettering,
              onChanged: (lettering) =>
                  _apply(viewModel, lettering: lettering!),
              options: [
                for (final lettering in Lettering.values)
                  SelectOption(value: lettering, label: lettering.label),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}
