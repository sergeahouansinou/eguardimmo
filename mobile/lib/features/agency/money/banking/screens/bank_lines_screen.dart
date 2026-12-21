import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/display/list_display_options.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/compact_row.dart';
import '../../../../../core/widgets/register_row.dart';
import '../../../../../core/widgets/status_pill.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../core/widgets/underline_tabs.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../banking_route_names.dart';
import '../models/bank_enums.dart';
import '../models/bank_line.dart';
import '../models/line_filter.dart';
import '../viewmodels/lines_viewmodels.dart';
import '../widgets/banking_common.dart';
import '../widgets/line_filter_sheet.dart';

class const BankLinesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<BankLinesViewModel>();
    final display = context.read<ListDisplayController<BankLine>>();
    final data = viewModel.state.dataOrNull;
    final filter = viewModel.filter;
    final canWrite = canWriteDomain(context, MoneyDomain.banking);
    final batch = viewModel.preselected.length;
    return SubPageScaffold(
      title: 'Transactions',
      fallbackRoute: MoneyRoutes.bankAccounts,
      action: AppButton(
        label: filter.activeCount == 0
            ? 'Filtres'
            : 'Filtres (${filter.activeCount})',
        style: AppButtonStyle.ghost,
        onPressed: () async {
          final next = await showLineFilterSheet(
            context,
            filter: filter,
            accounts: data?.accounts ?? const [],
          );
          if (next != null) await viewModel.apply(next);
        },
      ),
      bottom: UnderlineTabs(
        labels: [
          for (final tab in LineTab.values)
            switch (tab) {
              LineTab.toMatch when data != null =>
                '${tab.label} (${data.counts.unmatched})',
              LineTab.suggestions when data != null =>
                '${tab.label} (${data.counts.suggested})',
              _ => tab.label,
            },
        ],
        selectedIndex: LineTab.values.indexOf(filter.tab),
        onChanged: (index) =>
            viewModel.apply(filter.copyWith(tab: LineTab.values[index])),
      ),
      footer: canWrite && filter.tab == LineTab.suggestions && batch > 0
          ? AppButton(
              label:
                  'Accepter ${batch > 50 ? 50 : batch} suggestion'
                  '${batch > 1 ? 's' : ''} sûre${batch > 1 ? 's' : ''}',
              expanded: true,
              loading: viewModel.busy,
              onPressed: () async {
                final result = await viewModel.acceptPreselected();
                if (context.mounted) {
                  announce(context, result, 'Suggestions acceptées.');
                }
              },
            )
          : null,
      body: DisplayListView<BankLine>(
        controller: display,
        state: viewModel.state.map((data) => data.lines),
        onRefresh: viewModel.load,
        emptyMessage: switch (filter.tab) {
          LineTab.toMatch => 'Aucune ligne à pointer.',
          LineTab.suggestions => 'Aucune suggestion prête.',
          LineTab.matched => 'Aucune ligne pointée.',
          LineTab.ignored => 'Aucune ligne ignorée.',
        },
        itemBuilder: (context, line, mode) {
          final account = data?.account(line.accountId);
          void open() => Navigator.pushNamed<Object?>(
            context,
            BankingRoutes.line,
            arguments: ResourceArgs(line.id),
          ).then((_) => viewModel.load());
          final subtitle = [
            dayText(line.bookingDate),
            ?account?.label,
          ].join(' · ');
          final amount = signedMoney(line.amount, line.direction);
          return switch (mode) {
            DisplayMode.compact => CompactRow(
              title: line.title,
              subtitle: subtitle,
              trailing: amount,
              onTap: open,
            ),
            _ => RegisterRow(
              title: line.title,
              amount: amount,
              subtitle: subtitle,
              status: _status(line),
              onTap: open,
            ),
          };
        },
      ),
    );
  }

  Widget _status(BankLine line) {
    final suggestion = line.suggestion;
    if (line.state == LineState.unmatched && suggestion != null) {
      return StatusPill(
        label: suggestion.confidence.label,
        tone: toneOfConfidence(suggestion.confidence),
      );
    }
    return StatusPill(label: line.state.label, tone: toneOfState(line.state));
  }
}
