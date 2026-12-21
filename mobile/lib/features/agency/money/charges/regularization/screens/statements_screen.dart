import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../../core/display/list_display_options.dart';
import '../../../../../../core/routes/route_args.dart';
import '../../../../../../core/theme/app_spacing.dart';
import '../../../../../../core/widgets/app_button.dart';
import '../../../../../../core/widgets/async_body.dart';
import '../../../../../../core/widgets/inline_message.dart';
import '../../../../../../core/widgets/skeleton.dart';
import '../../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../../../../core/widgets/underline_tabs.dart';
import '../../../money_route_names.dart';
import '../../charges_route_names.dart';
import '../models/statement_overview.dart';
import '../viewmodels/statements_overview_viewmodel.dart';
import '../widgets/regularization_tiles.dart';
import '../widgets/statements_header.dart';

class const StatementsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<StatementsOverviewViewModel>();
    final data = viewModel.state.dataOrNull;
    final selected = statementsTabs.indexWhere(
      (tab) => tab.$1 == viewModel.query.tab,
    );
    return SubPageScaffold(
      title: 'Décomptes des locataires',
      fallbackRoute: MoneyRoutes.exercises,
      bottom: UnderlineTabs(
        labels: [for (final tab in statementsTabs) tabLabel(data, tab)],
        selectedIndex: selected < 0 ? 0 : selected,
        onChanged: (index) => viewModel.selectTab(statementsTabs[index].$1),
      ),
      body: AsyncBody<StatementsOverview>(
        state: viewModel.state,
        onRetry: viewModel.load,
        skeleton: SkeletonKind.list,
        builder: (context, overview) => RefreshIndicator(
          onRefresh: viewModel.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.screenGutter),
            children: [
              StatementKpisView(overview.kpis),
              const SizedBox(height: AppSpacing.lg),
              StatementFilters(viewModel),
              const SizedBox(height: AppSpacing.lg),
              if (overview.rows.isEmpty)
                Text(
                  'Aucun décompte pour ces critères.',
                  style: Theme.of(context).textTheme.bodyMedium,
                )
              else
                for (final row in overview.rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: statementRowTile(
                      context,
                      row,
                      DisplayMode.list,
                      () async {
                        await Navigator.pushNamed<Object?>(
                          context,
                          ChargesRoutes.statement,
                          arguments: ResourceArgs(row.id),
                        );
                        if (context.mounted) await viewModel.load();
                      },
                    ),
                  ),
              if (viewModel.moreError case final message?)
                InlineMessage(message: message),
              if (overview.hasMore)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: AppButton(
                    label:
                        'Voir la suite (${overview.rows.length} sur ${overview.total})',
                    style: AppButtonStyle.outline,
                    expanded: true,
                    loading: viewModel.loadingMore,
                    onPressed: viewModel.loadingMore
                        ? null
                        : viewModel.loadMore,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
