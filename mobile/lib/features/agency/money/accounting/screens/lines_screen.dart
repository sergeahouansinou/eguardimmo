import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/display/display_list_view.dart';
import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/action_row.dart';
import '../../../../../core/widgets/app_button.dart';
import '../../../../../core/widgets/app_icon_button.dart';
import '../../../../../core/widgets/confirm_sheet.dart';
import '../../../../../core/widgets/info_card.dart';
import '../../../../../core/widgets/inline_message.dart';
import '../../../../../core/widgets/key_value_row.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../services/agency_service.dart';
import '../../models/money_access.dart';
import '../../money_route_names.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../accounting_route_names.dart';
import '../models/journal_line.dart';
import '../services/accounting_service.dart';
import '../viewmodels/lines_viewmodel.dart';
import '../widgets/export_lines_csv.dart';
import '../widgets/line_filters_sheet.dart';
import '../widgets/line_sheet.dart';
import '../widgets/line_tiles.dart';
import '../widgets/load_more_footer.dart';

class const LinesScreen({super.key}) extends StatefulWidget {
  @override
  State<LinesScreen> createState() => _LinesScreenState();
}

class _LinesScreenState() extends State<LinesScreen> {
  String? _error;

  bool get _canMatch {
    final access = context.read<MoneyAccessViewModel>().state.dataOrNull;
    return access?.canWrite(MoneyDomain.accountingMatching) ?? false;
  }

  Future<void> _filters(LinesViewModel viewModel) async {
    final next = await showLineFiltersSheet(
      context,
      filters: viewModel.filters,
      sources: LineFilterSources(
        accounting: context.read<AccountingService>(),
        agency: context.read<AgencyService>(),
        organization: viewModel.organization,
      ),
    );
    if (next != null) await viewModel.apply(next);
  }

  Future<void> _open(LinesViewModel viewModel, JournalLine line) async {
    final canMatch = _canMatch;
    final action = await showLineSheet(
      context,
      line: line,
      canMatch: canMatch,
      selected: viewModel.isSelected(line.id),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case LineAction.openEntry:
        await Navigator.pushNamed<Object?>(
          context,
          AccountingRoutes.entry,
          arguments: ResourceArgs(line.entryId),
        );
      case LineAction.openLease:
        await Navigator.pushNamed<Object?>(
          context,
          AccountingRoutes.leaseStatement,
          arguments: LeaseStatementArgs(
            lease: line.leaseId!,
            currency: viewModel.currency,
            label: line.party?.displayName,
          ),
        );
      case LineAction.toggle:
        viewModel
          ..startSelecting()
          ..toggle(line);
      case LineAction.unmatch:
        await _unmatch(viewModel, line);
    }
  }

  Future<void> _unmatch(LinesViewModel viewModel, JournalLine line) async {
    final match = line.match;
    if (match == null) return;
    final confirmed = await confirmAction(
      context,
      title: 'Délettrer ${match.code} ?',
      message:
          'Toutes les lignes du lettrage ${match.code} redeviennent non lettrées.',
      confirmLabel: 'Délettrer',
      keepLabel: 'Garder le lettrage',
    );
    if (!confirmed || !mounted) return;
    await _report(viewModel.unmatch(match.id), 'Lettrage supprimé.');
  }

  Future<void> _match(LinesViewModel viewModel) async {
    final selection = viewModel.selection;
    final confirmed = await confirmAction(
      context,
      title: 'Lettrer ${selection.count} lignes ?',
      message:
          'Débit ${selection.debit?.text ?? '—'} · Crédit ${selection.credit?.text ?? '—'}. '
          'Le serveur vérifie que les lignes s’équilibrent.',
      confirmLabel: 'Lettrer',
      keepLabel: 'Annuler',
      destructive: false,
    );
    if (!confirmed || !mounted) return;
    await _report(viewModel.match(), 'Lignes lettrées.');
  }

  Future<void> _report(Future<WriteResult> action, String success) async {
    setState(() => _error = null);
    final result = await action;
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LinesViewModel>();
    final display = context.read<ListDisplayController<JournalLine>>();
    final data = viewModel.state.dataOrNull;
    final canMatch = _canMatch;
    final selection = viewModel.selection;
    return SubPageScaffold(
      title: 'Lignes de journal',
      fallbackRoute: MoneyRoutes.entries,
      action: ActionRow(
        alignment: WrapAlignment.end,
        children: [
          AppIconButton(
            icon: Icons.tune_rounded,
            tooltip: viewModel.filters.activeCount == 0
                ? 'Filtres'
                : 'Filtres (${viewModel.filters.activeCount})',
            onPressed: () => _filters(viewModel),
          ),
          AppIconButton(
            icon: Icons.ios_share_rounded,
            tooltip: 'Exporter les lignes en CSV',
            onPressed: data == null
                ? null
                : () => exportLinesCsv(
                    context,
                    organization: viewModel.organization,
                    filters: viewModel.filters,
                  ),
          ),
        ],
      ),
      footer: viewModel.selecting
          ? _SelectionBar(
              selection: selection,
              busy: viewModel.busy,
              onMatch: () => _match(viewModel),
              onCancel: viewModel.stopSelecting,
            )
          : data != null && data.hasMore
          ? LoadMoreFooter(
              hasMore: true,
              loading: viewModel.loadingMore,
              failure: viewModel.moreFailure,
              onLoadMore: viewModel.loadMore,
            )
          : null,
      body: Column(
        children: [
          if (data != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.md,
                AppSpacing.screenGutter,
                0,
              ),
              child: InfoCard(
                child: Column(
                  children: [
                    KeyValueRow(
                      label: 'Lignes',
                      value: '${data.lines.length} sur ${data.totals.total}',
                    ),
                    KeyValueRow(
                      label: 'Total débit',
                      value: data.totals.debit.text,
                    ),
                    KeyValueRow(
                      label: 'Total crédit',
                      value: data.totals.credit.text,
                    ),
                  ],
                ),
              ),
            ),
          if (_error case final message?)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenGutter),
              child: InlineMessage(message: message),
            ),
          if (canMatch && data != null && !viewModel.selecting)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenGutter,
                ),
                child: AppButton(
                  label: 'Lettrer des lignes',
                  style: AppButtonStyle.ghost,
                  onPressed: viewModel.startSelecting,
                ),
              ),
            ),
          Expanded(
            child: DisplayListView<JournalLine>(
              controller: display,
              state: viewModel.state.map((data) => data.lines),
              onRefresh: viewModel.load,
              emptyMessage: 'Aucune ligne pour ces filtres.',
              itemBuilder: (context, line, mode) => JournalLineTile(
                line: line,
                mode: mode,
                selected: viewModel.isSelected(line.id),
                showBalance: false,
                onTap: viewModel.selecting && line.match == null
                    ? () => viewModel.toggle(line)
                    : () => _open(viewModel, line),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _SelectionBar({
  required final LineSelection selection,
  required final bool busy,
  required final VoidCallback onMatch,
  required final VoidCallback onCancel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        selection.count == 0
            ? 'Touchez des lignes non lettrées pour les sélectionner.'
            : '${selection.count} ligne${selection.count > 1 ? 's' : ''} · '
                  'Débit ${selection.debit?.text ?? '—'} · Crédit ${selection.credit?.text ?? '—'}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      const SizedBox(height: AppSpacing.sm),
      AppButton(
        label: 'Lettrer (${selection.count})',
        expanded: true,
        loading: busy,
        onPressed: selection.count < 2 || busy ? null : onMatch,
      ),
      AppButton(
        label: 'Annuler la sélection',
        style: AppButtonStyle.ghost,
        expanded: true,
        onPressed: busy ? null : onCancel,
      ),
    ],
  );
}
