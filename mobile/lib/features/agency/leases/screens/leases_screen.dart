import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/display/display_list_view.dart';
import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_choice_chip.dart';
import '../../../../core/widgets/app_icon_button.dart';
import '../../../../core/widgets/inline_message.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/sub_page_scaffold.dart';
import '../../models/agency_access.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/lease_access.dart';
import '../models/lease_summary.dart';
import '../viewmodels/leases_list_viewmodel.dart';
import '../widgets/lease_cards.dart';

class const LeasesScreen({super.key}) extends StatefulWidget {
  @override
  State<LeasesScreen> createState() => _LeasesScreenState();
}

class _LeasesScreenState() extends State<LeasesScreen> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _open(LeaseSummary lease) async {
    final viewModel = context.read<LeasesListViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyLease,
      arguments: ResourceArgs(lease.id),
    );
    if (mounted) await viewModel.load();
  }

  Future<void> _create() async {
    final viewModel = context.read<LeasesListViewModel>();
    await Navigator.pushNamed<Object?>(context, RouteName.agencyLeaseForm);
    if (mounted) await viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeasesListViewModel>();
    final display = context.read<ListDisplayController<LeaseSummary>>();
    final AgencyAccess? access = context
        .watch<AgencyAccessViewModel>()
        .state
        .dataOrNull;
    final today = context.read<AppClock>().now();
    return SubPageScaffold(
      title: 'Baux',
      fallbackRoute: RouteName.agencyHome,
      action: LeaseAccess.canWrite(access)
          ? AppIconButton(
              icon: Icons.add_rounded,
              tooltip: 'Nouveau bail',
              onPressed: _create,
            )
          : null,
      bottom: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: AppSpacing.control,
              child: TextField(
                controller: _query,
                textInputAction: TextInputAction.search,
                onSubmitted: viewModel.search,
                decoration: InputDecoration(
                  hintText: 'Référence du bail (BL-2026-0001)',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: AppSpacing.icon,
                  ),
                  suffixIcon: viewModel.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Effacer la recherche',
                          icon: const Icon(
                            Icons.close_rounded,
                            size: AppSpacing.icon,
                          ),
                          onPressed: () {
                            _query.clear();
                            viewModel.search('');
                          },
                        ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ChipRow(
              children: [
                for (final filter in LeaseListFilter.values)
                  AppChoiceChip(
                    label: filter.label,
                    selected: filter == viewModel.filter,
                    onSelected: () => viewModel.select(filter),
                  ),
              ],
            ),
          ],
        ),
      ),
      body: DisplayListView<LeaseSummary>(
        controller: display,
        state: viewModel.state,
        onRefresh: viewModel.load,
        emptyMessage: viewModel.query.isEmpty
            ? 'Aucun bail ne correspond à ce filtre.'
            : 'Aucun bail ne porte cette référence.',
        header: [
          if (viewModel.loadingMore)
            const InlineMessage(
              message: 'Chargement des baux suivants…',
              tone: PillTone.info,
            ),
          if (viewModel.moreError case final message?)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InlineMessage(message: message),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: viewModel.retryMore,
                    child: const Text('Réessayer'),
                  ),
                ),
              ],
            ),
        ],
        itemBuilder: (context, lease, mode) => LeaseRow(
          lease: lease,
          mode: mode,
          today: today,
          onTap: () => _open(lease),
        ),
      ),
    );
  }
}
