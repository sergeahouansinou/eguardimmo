import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/async_body.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../shared/planche/planche.dart';
import '../models/activity_entry.dart';
import '../viewmodels/activity_viewmodel.dart';
import '../widgets/activity_detail_sheet.dart';
import '../widgets/activity_tile.dart';

class const ActivityScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ActivityViewModel>();
    return SubPageScaffold(
      title: 'Journal d’activité',
      fallbackRoute: RouteName.agencyMenu,
      body: viewModel.forbidden
          ? const StateMessage(
              icon: Icons.lock_outline_rounded,
              title: 'Accès réservé',
              message: ActivityViewModel.forbiddenMessage,
            )
          : _Content(viewModel: viewModel),
    );
  }
}

class const _Content({required final ActivityViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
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
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              PlancheStatusFilter<ActivityGroup>(
                semanticLabel: 'Filtrer par domaine',
                options: [
                  for (final group in ActivityGroup.values)
                    PlancheFilterOption(value: group, label: group.label),
                ],
                selected: viewModel.group,
                isSet: viewModel.group != ActivityGroup.all,
                onSelected: viewModel.selectGroup,
              ),
              PlancheStatusFilter<ActivityPeriod>(
                semanticLabel: 'Filtrer par période',
                options: [
                  for (final period in ActivityPeriod.values)
                    PlancheFilterOption(value: period, label: period.label),
                ],
                selected: viewModel.period,
                isSet: viewModel.period != ActivityPeriod.all,
                onSelected: viewModel.selectPeriod,
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: viewModel.load,
            child: AsyncBody<List<ActivityEntry>>(
              skeleton: SkeletonKind.list,
              state: viewModel.state,
              onRetry: viewModel.load,
              isEmpty: (items) => items.isEmpty,
              emptyTitle: 'Aucune activité',
              emptyMessage: 'Aucune entrée ne correspond à ces filtres.',
              builder: (context, items) =>
                  _List(viewModel: viewModel, items: items),
            ),
          ),
        ),
      ],
    );
  }
}

class const _List({
  required final ActivityViewModel viewModel,
  required final List<ActivityEntry> items,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final now = context.read<AppClock>().now();
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      itemCount: items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index == items.length) return _Footer(viewModel: viewModel);
        final entry = items[index];
        return ActivityTile(
          entry: entry,
          now: now,
          onOpen: () => showActivityDetail(
            context,
            organization: viewModel.organization,
            entry: entry,
          ),
        );
      },
    );
  }
}

class const _Footer({required final ActivityViewModel viewModel})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!viewModel.hasMore && viewModel.actionError == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (viewModel.actionError case final error?) ...[
          InlineMessage(message: error),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (viewModel.hasMore)
          AppButton(
            label: 'Afficher plus',
            style: AppButtonStyle.outline,
            loading: viewModel.loadingMore,
            onPressed: viewModel.loadMore,
          ),
      ],
    );
  }
}
