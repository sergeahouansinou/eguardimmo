import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../planning/widgets/planning_body.dart';
import '../../planning/widgets/planning_list_header.dart';
import '../../planning/widgets/planning_support.dart';
import '../../planning/widgets/planning_title.dart';
import '../../shared/planche/planche.dart';
import '../models/request_enums.dart';
import '../models/service_request.dart';
import '../service_requests_route_names.dart';
import '../viewmodels/requests_list_viewmodel.dart';
import '../widgets/request_card.dart';
import '../widgets/request_filter_sheet.dart';
import '../widgets/request_stats_view.dart';

/// Planche 119 : demandes de service, filtre de statut, recherche et stats.
class const ServiceRequestsScreen({super.key}) extends StatefulWidget {
  @override
  State<ServiceRequestsScreen> createState() => _ServiceRequestsScreenState();
}

class _ServiceRequestsScreenState() extends State<ServiceRequestsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(
    RequestsListViewModel viewModel,
    String route, {
    Object? arguments,
  }) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) unawaited(viewModel.load());
  }

  Future<void> _filters(RequestsListViewModel viewModel) async {
    final result = await showRequestFilterSheet(context, (
      priority: viewModel.priority,
      overdueOnly: viewModel.overdueOnly,
    ));
    if (result == null) return;
    viewModel.applyAdvanced(
      priority: result.priority,
      overdueOnly: result.overdueOnly,
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<RequestsListViewModel>();
    final canManage = canManagePlanning(context);
    final onList = viewModel.tab == RequestsTab.requests;
    return PlanchePage(
      header: const PlanningListHeader(),
      filters: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlanningTitle(
            title: 'Demandes de service',
            size: PlancheTitleSize.large,
            addTooltip: 'Nouvelle demande',
            onAdd: canManage && onList
                ? () => unawaited(_open(viewModel, ServiceRequestRoutes.form))
                : null,
            trailing: PlancheStatusFilter<RequestFilter>(
              options: [
                for (final filter in RequestFilter.values)
                  PlancheFilterOption(value: filter, label: filter.menuLabel),
              ],
              selected: viewModel.filter,
              isSet: viewModel.filter != RequestFilter.all,
              onSelected: viewModel.selectFilter,
            ),
          ),
          PlancheTabs(
            labels: [for (final tab in RequestsTab.values) tab.label],
            selectedIndex: viewModel.tab.index,
            onChanged: (index) =>
                viewModel.selectTab(RequestsTab.values[index]),
          ),
          if (onList)
            PlancheFilterZone(
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: PlancheSearchField(
                        controller: _search,
                        hint: 'Objet, lot, référence…',
                        semanticLabel: 'Rechercher une demande',
                        onChanged: viewModel.setSearch,
                      ),
                    ),
                    PlancheHeaderAction(
                      icon: PlancheIcons.sliders,
                      tooltip: 'Filtres',
                      highlighted: viewModel.hasAdvancedFilters,
                      onPressed: () => unawaited(_filters(viewModel)),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
      body: PlanningBody<ServiceRequestsData>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, data) {
          final now = context.read<AppClock>().now();
          final today = DateTime(now.year, now.month, now.day);
          if (!onList) {
            return PlancheScroll(
              onRefresh: viewModel.load,
              children: [RequestStatsView(viewModel.stats(data, today))],
            );
          }
          final requests = viewModel.visible(data, today);
          return PlancheScroll(
            onRefresh: viewModel.load,
            children: [
              if (requests.isEmpty)
                const PlancheEmpty(
                  title: 'Aucune demande trouvée',
                  message: 'Changez de filtre ou créez une demande.',
                  icon: PlancheIcons.wrench,
                )
              else
                PlancheRegister(
                  children: [
                    for (final request in requests)
                      RequestCard(
                        request,
                        nature: data.natureOf(request),
                        onTap: () => unawaited(
                          _open(
                            viewModel,
                            ServiceRequestRoutes.detail,
                            arguments: ResourceArgs(request.id),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
