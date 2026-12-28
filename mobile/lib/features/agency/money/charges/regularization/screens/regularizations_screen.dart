import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/routes/app_routes.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/state/load_state.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/app_icon_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/ruled.dart';
import '../../../../../../core/widgets/skeleton.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../charges_route_names.dart';
import '../../common/widgets/charges_org_page.dart';
import '../models/statement_overview.dart';
import '../viewmodels/statements_overview_viewmodel.dart';
import '../widgets/list/regularization_empty.dart';
import '../widgets/list/regularization_filter_sheet.dart';
import '../widgets/list/regularization_kpis.dart';
import '../widgets/list/regularization_row.dart';
import '../widgets/list/regularization_search_row.dart';
import '../widgets/list/regularization_status_menu.dart';
import '../widgets/shared/regularization_icons.dart';

class const RegularizationsScreen({super.key}) extends StatefulWidget {
  @override
  State<RegularizationsScreen> createState() => _RegularizationsScreenState();
}

class _RegularizationsScreenState() extends State<RegularizationsScreen> {
  static const _debounce = Duration(milliseconds: 350);

  final _search = TextEditingController();
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _typed(StatementsOverviewViewModel viewModel, String text) {
    _timer?.cancel();
    _timer = Timer(_debounce, () => viewModel.search(text));
  }

  void _submitted(StatementsOverviewViewModel viewModel, String text) {
    _timer?.cancel();
    viewModel.search(text);
  }

  Future<void> _open(
    StatementsOverviewViewModel viewModel,
    StatementRow row,
  ) async {
    await Navigator.pushNamed<Object?>(
      context,
      ChargesRoutes.statement,
      arguments: ItemArgs<StatementRow>(row),
    );
    if (mounted) await viewModel.load();
  }

  Future<void> _create(StatementsOverviewViewModel viewModel) async {
    await Navigator.pushNamed<Object?>(context, ChargesRoutes.exerciseNew);
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StatementsOverviewViewModel>();
    final permissions = context.chargesPermissions;
    return SubPageScaffold(
      title: 'Régularisation des charges',
      fallbackRoute: RouteName.agencyMoneyHome,
      action: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIconButton(
            icon: Icons.folder_open_outlined,
            tooltip: 'Exercices de régularisation',
            onPressed: () =>
                Navigator.pushNamed<Object?>(context, ChargesRoutes.statements),
          ),
          if (permissions.write)
            AppIconButton(
              icon: RegIcons.add,
              tooltip: 'Nouvelle régularisation',
              onPressed: () => _create(viewModel),
            ),
        ],
      ),
      bottom: viewModel.last == null
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.sm,
                AppSpacing.screenGutter,
                0,
              ),
              child: RegularizationSearchRow(
                controller: _search,
                onChanged: (text) => _typed(viewModel, text),
                onSubmitted: (text) => _submitted(viewModel, text),
                onOpenFilters: () =>
                    showRegularizationFilters(context, viewModel),
              ),
            ),
      body: viewModel.last == null
          ? AsyncBody<StatementsOverview>(
              state: viewModel.state,
              onRetry: viewModel.load,
              skeleton: SkeletonKind.list,
              builder: (context, _) => const SizedBox.shrink(),
            )
          : RefreshIndicator(
              onRefresh: viewModel.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.screenGutter),
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: RegularizationStatusMenu(
                      selected: viewModel.status,
                      onSelected: viewModel.selectStatus,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  RegularizationKpis(
                    toClaim: viewModel.last!.kpis.toClaim.amount,
                    toRefund: viewModel.last!.kpis.toRefund.amount,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ..._content(viewModel),
                ],
              ),
            ),
    );
  }

  List<Widget> _content(StatementsOverviewViewModel viewModel) {
    final overview = viewModel.state.dataOrNull;
    if (overview == null) {
      return switch (viewModel.state) {
        Failed<StatementsOverview>(:final message) => [
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Réessayer',
            style: AppButtonStyle.outline,
            expanded: true,
            onPressed: viewModel.load,
          ),
        ],
        _ => [
          const Padding(
            padding: EdgeInsets.all(AppSpacing.xl),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      };
    }
    final rows = viewModel.visibleRows(overview);
    return [
      if (rows.isEmpty)
        const RegularizationEmpty()
      else
        RuledGroup(
          children: [
            for (final row in rows)
              RegularizationRow(row: row, onTap: () => _open(viewModel, row)),
          ],
        ),
      if (viewModel.moreError case final message?) ...[
        const SizedBox(height: AppSpacing.md),
        InlineMessage(message: message),
      ],
      if (overview.hasMore && !viewModel.filtersRows) ...[
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label:
              'Voir la suite (${overview.rows.length} sur ${overview.total})',
          style: AppButtonStyle.outline,
          expanded: true,
          loading: viewModel.loadingMore,
          onPressed: viewModel.loadingMore ? null : viewModel.loadMore,
        ),
      ],
    ];
  }
}
