import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/app_clock.dart';
import '../../shared/planche/planche.dart';
import '../models/team_enums.dart';
import '../models/team_service.dart';
import '../models/team_unavailability.dart';
import '../models/team_week.dart';
import '../planning_route_names.dart';
import '../viewmodels/team_forms_viewmodel.dart';
import '../viewmodels/team_lists_viewmodels.dart';
import '../viewmodels/team_week_viewmodel.dart';
import '../widgets/planning_body.dart';
import '../widgets/planning_list_header.dart';
import '../widgets/planning_support.dart';
import '../widgets/planning_title.dart';
import '../widgets/team_cards.dart';
import '../widgets/team_create_sheets.dart';
import '../widgets/team_stats_view.dart';
import '../widgets/week_board.dart';

enum _Tab(final String label, final String addTooltip) {
  planning('Planning', 'Nouvelle affectation'),
  services('Services', 'Nouveau service'),
  unavailabilities('Indispo.', 'Nouvelle indisponibilité'),
  stats('Stats', ''),
}

/// Planning d'équipe : semaine, services, indisponibilités et chiffres.
class const TeamPlanningScreen({super.key}) extends StatefulWidget {
  @override
  State<TeamPlanningScreen> createState() => _TeamPlanningScreenState();
}

class _TeamPlanningScreenState() extends State<TeamPlanningScreen> {
  _Tab _tab = _Tab.planning;

  Future<void> _push(String route, String id) async {
    await Navigator.pushNamed<Object?>(
      context,
      route,
      arguments: ResourceArgs(id),
    );
    if (mounted) await _reloadAll();
  }

  Future<void> _reloadAll({bool week = true}) => Future.wait([
    if (week) context.read<TeamWeekViewModel>().load(),
    context.read<TeamServicesViewModel>().load(),
    context.read<TeamUnavailabilitiesViewModel>().load(),
    context.read<TeamStatsViewModel>().load(),
  ]);

  Future<void> _create() async {
    final forms = context.read<TeamFormsViewModel>();
    await forms.load(keepPrevious: false);
    if (!mounted) return;
    final lookups = forms.state.dataOrNull;
    if (lookups == null && _tab != _Tab.services) {
      showPlancheToast(
        context,
        'Impossible de charger les choix. Réessayez.',
        error: true,
      );
      return;
    }
    final week = context.read<TeamWeekViewModel>();
    DateTime? assignedOn;
    final created = await switch (_tab) {
      _Tab.planning => showAssignmentSheet(context, lookups!, (draft) {
        assignedOn = draft.onDate;
        return forms.createAssignment(draft);
      }),
      _Tab.services => showServiceSheet(context, forms.createService),
      _Tab.unavailabilities => showUnavailabilitySheet(
        context,
        lookups!,
        forms.createUnavailability,
      ),
      _Tab.stats => Future<bool?>.value(),
    };
    if (created != true || !mounted) return;
    showPlancheToast(context, switch (_tab) {
      _Tab.planning => 'Affectation créée avec succès',
      _Tab.services => 'Service créé avec succès',
      _Tab.unavailabilities => 'Indisponibilité créée avec succès',
      _Tab.stats => '',
    });
    if (_tab == _Tab.services) {
      context.read<TeamServicesViewModel>().setFilter(ServiceFilter.all);
    }
    if (_tab == _Tab.unavailabilities) {
      context.read<TeamUnavailabilitiesViewModel>().setFilter(
        UnavailabilityFilter.all,
      );
    }
    final target = assignedOn;
    if (target != null) unawaited(week.showWeekOf(target));
    await _reloadAll(week: target == null);
  }

  @override
  Widget build(BuildContext context) {
    final canWrite = canManagePlanning(context);
    final week = context.watch<TeamWeekViewModel>();
    final services = context.watch<TeamServicesViewModel>();
    final unavailabilities = context.watch<TeamUnavailabilitiesViewModel>();
    final stats = context.watch<TeamStatsViewModel>();
    return PlanchePage(
      header: const PlanningListHeader(),
      filters: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlanningTitle(
            title: 'Planning équipe',
            addTooltip: _tab.addTooltip,
            onAdd: canWrite && _tab != _Tab.stats
                ? () => unawaited(_create())
                : null,
            trailing: switch (_tab) {
              _Tab.planning => PlancheStatusFilter<WeekLayer>(
                options: [
                  for (final layer in WeekLayer.values)
                    PlancheFilterOption(value: layer, label: layer.label),
                ],
                selected: week.layer,
                isSet: week.layer != WeekLayer.all,
                onSelected: week.setLayer,
              ),
              _Tab.services => PlancheStatusFilter<ServiceFilter>(
                options: [
                  for (final filter in ServiceFilter.values)
                    PlancheFilterOption(value: filter, label: filter.label),
                ],
                selected: services.filter,
                isSet: services.filter != ServiceFilter.all,
                onSelected: services.setFilter,
              ),
              _Tab.unavailabilities =>
                PlancheStatusFilter<UnavailabilityFilter>(
                  options: [
                    for (final filter in UnavailabilityFilter.values)
                      PlancheFilterOption(value: filter, label: filter.label),
                  ],
                  selected: unavailabilities.filter,
                  isSet: unavailabilities.filter != UnavailabilityFilter.all,
                  onSelected: unavailabilities.setFilter,
                ),
              _Tab.stats => null,
            },
          ),
          PlancheTabs(
            labels: [for (final tab in _Tab.values) tab.label],
            selectedIndex: _tab.index,
            onChanged: (index) => setState(() => _tab = _Tab.values[index]),
          ),
        ],
      ),
      body: switch (_tab) {
        _Tab.planning => _PlanningTab(viewModel: week, onOpen: _push),
        _Tab.services => PlanningBody<List<TeamService>>(
          state: services.state,
          onRetry: services.load,
          builder: (context, all) {
            final shown = services.visible(all);
            return PlancheScroll(
              hasDock: false,
              onRefresh: services.load,
              children: [
                if (shown.isEmpty)
                  const PlancheEmpty(
                    title: 'Aucun service trouvé',
                    message: 'Modifiez le filtre de statut.',
                    icon: PlancheIcons.clock,
                  )
                else
                  PlancheRegister(
                    children: [
                      for (final service in shown)
                        ServiceRow(
                          key: ValueKey(service.id),
                          service: service,
                          onTap: () => unawaited(
                            _push(PlanningRoutes.service, service.id),
                          ),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
        _Tab.unavailabilities => PlanningBody<List<TeamUnavailability>>(
          state: unavailabilities.state,
          onRetry: unavailabilities.load,
          builder: (context, all) {
            final shown = unavailabilities.visible(all);
            return PlancheScroll(
              onRefresh: unavailabilities.load,
              children: [
                if (shown.isEmpty)
                  const PlancheEmpty(
                    title: 'Aucune indisponibilité trouvée',
                    message: 'Modifiez le filtre d’approbation.',
                    icon: PlancheIcons.calendar,
                  )
                else
                  PlancheRegister(
                    children: [
                      for (final item in shown)
                        UnavailabilityRow(
                          key: ValueKey(item.id),
                          unavailability: item,
                          onTap: () => unawaited(
                            _push(PlanningRoutes.unavailability, item.id),
                          ),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
        _Tab.stats => PlanningBody<TeamOverview>(
          state: stats.state,
          onRetry: stats.load,
          builder: (context, overview) => PlancheScroll(
            onRefresh: stats.load,
            children: [TeamStatsView(overview: overview)],
          ),
        ),
      },
    );
  }
}

class const _PlanningTab({
  required final TeamWeekViewModel viewModel,
  required final Future<void> Function(String route, String id) onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final clock = context.read<AppClock>().now();
    final today = DateTime(clock.year, clock.month, clock.day);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WeekSelector(
          week: viewModel.week,
          isCurrent: viewModel.isCurrent,
          onPrevious: () => unawaited(viewModel.shift(-1)),
          onNext: () => unawaited(viewModel.shift(1)),
          onToday: () => unawaited(viewModel.goToday()),
        ),
        Expanded(
          child: PlanningBody<WeekPlan>(
            state: viewModel.state,
            onRetry: viewModel.load,
            builder: (context, plan) => RefreshIndicator(
              onRefresh: viewModel.load,
              child: ListView(
                children: [
                  WeekColumns(
                    plan: plan,
                    layer: viewModel.layer,
                    today: today,
                    onOpenAssignment: (id) =>
                        unawaited(onOpen(PlanningRoutes.assignment, id)),
                    onOpenUnavailability: (id) =>
                        unawaited(onOpen(PlanningRoutes.unavailability, id)),
                    onOpenTask: (id) =>
                        unawaited(onOpen(RouteName.agencyTask, id)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
