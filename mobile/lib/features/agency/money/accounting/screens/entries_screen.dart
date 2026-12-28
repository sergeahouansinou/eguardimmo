import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../forms/select_field.dart';
import '../accounting_route_names.dart';
import '../models/accounting_labels.dart';
import '../models/journal_entry.dart';
import '../viewmodels/entries_viewmodel.dart';
import '../widgets/filter_row.dart';
import '../widgets/line_tiles.dart';
import '../widgets/load_more_footer.dart';
import '../widgets/period_sheet.dart';

class const EntriesScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<EntriesViewModel>();
    final display = context.read<ListDisplayController<JournalEntry>>();
    return SubPageScaffold(
      title: 'Écritures',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: AppIconButton(
        icon: Icons.table_rows_outlined,
        tooltip: 'Lignes et lettrage',
        onPressed: () =>
            Navigator.pushNamed<Object?>(context, AccountingRoutes.lines),
      ),
      footer: viewModel.hasMore
          ? LoadMoreFooter(
              hasMore: true,
              loading: viewModel.loadingMore,
              failure: viewModel.moreFailure,
              onLoadMore: viewModel.loadMore,
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenGutter,
              AppSpacing.md,
              AppSpacing.screenGutter,
              0,
            ),
            child: _Filters(viewModel: viewModel),
          ),
          Expanded(
            child: DisplayListView<JournalEntry>(
              controller: display,
              state: viewModel.state,
              onRefresh: viewModel.load,
              emptyMessage: 'Aucune écriture pour ces critères.',
              itemBuilder: (context, entry, mode) => EntryTile(
                entry: entry,
                mode: mode,
                onTap: () => Navigator.pushNamed<Object?>(
                  context,
                  AccountingRoutes.entry,
                  arguments: ResourceArgs(entry.id),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _Filters({required final EntriesViewModel viewModel})
    extends StatelessWidget {
  Future<void> _pickPeriod(BuildContext context) async {
    final now = DateTime.now();
    final range = await showPeriodSheet(
      context,
      from: viewModel.from ?? DateTime(now.year),
      to: viewModel.to ?? DateTime(now.year, now.month, now.day),
    );
    if (range != null) {
      await viewModel.filter(
        journal: viewModel.journal,
        from: range.from,
        to: range.to,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final from = viewModel.from;
    final to = viewModel.to;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            AppSpacing.sm,
            AppSpacing.screenGutter,
            0,
          ),
          child: SelectField<String?>(
            label: 'Journal',
            value: viewModel.journal,
            onChanged: (journal) => viewModel.filter(
              journal: journal,
              from: viewModel.from,
              to: viewModel.to,
            ),
            options: [
              const SelectOption(value: null, label: 'Tous les journaux'),
              for (final entry in AccountingLabels.journals.entries)
                SelectOption(value: entry.key, label: entry.value),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        FilterRow(
          label: 'Période',
          value: from == null || to == null
              ? 'Toutes les dates'
              : rangeText(from, to),
          onTap: () => _pickPeriod(context),
        ),
        if (from != null)
          ActionRow(
            alignment: WrapAlignment.start,
            children: [
              AppButton(
                label: 'Retirer la période',
                style: AppButtonStyle.ghost,
                onPressed: () => viewModel.filter(journal: viewModel.journal),
              ),
            ],
          ),
      ],
    );
  }
}
