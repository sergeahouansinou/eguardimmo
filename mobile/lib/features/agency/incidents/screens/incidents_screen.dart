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
import '../incidents_route_names.dart';
import '../models/incident.dart';
import '../models/incident_enums.dart';
import '../viewmodels/incidents_list_viewmodel.dart';
import '../widgets/incident_card.dart';

/// Planche 115 : incidents, filtre de statut et recherche.
class const IncidentsScreen({super.key}) extends StatefulWidget {
  @override
  State<IncidentsScreen> createState() => _IncidentsScreenState();
}

class _IncidentsScreenState() extends State<IncidentsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(
    IncidentsListViewModel viewModel,
    String route, {
    Object? arguments,
  }) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) unawaited(viewModel.load());
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<IncidentsListViewModel>();
    final canManage = canManagePlanning(context);
    return PlanchePage(
      header: const PlanningListHeader(),
      filters: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PlanningTitle(
            title: 'Maintenance & Incidents',
            size: PlancheTitleSize.large,
            addTooltip: 'Signaler un incident',
            onAdd: canManage
                ? () => unawaited(_open(viewModel, IncidentRoutes.form))
                : null,
            trailing: PlancheStatusFilter<IncidentStatus?>(
              options: [
                const PlancheFilterOption(value: null, label: 'Tous'),
                for (final status in IncidentStatus.values)
                  PlancheFilterOption(value: status, label: status.filterLabel),
              ],
              selected: viewModel.status,
              isSet: viewModel.status != null,
              onSelected: viewModel.selectStatus,
            ),
          ),
          PlancheFilterZone(
            children: [
              PlancheSearchField(
                controller: _search,
                hint: 'Rechercher un incident…',
                semanticLabel: 'Rechercher un incident',
                onChanged: viewModel.setSearch,
              ),
            ],
          ),
        ],
      ),
      body: PlanningBody<IncidentsPage>(
        state: viewModel.state,
        onRetry: viewModel.load,
        builder: (context, page) {
          final incidents = viewModel.visible(page);
          final now = context.read<AppClock>().now();
          return PlancheScroll(
            onRefresh: viewModel.load,
            children: [
              if (incidents.isEmpty)
                const PlancheEmpty(
                  title: 'Aucun incident trouvé',
                  message: 'Changez de filtre ou signalez un nouvel incident.',
                  icon: PlancheIcons.home,
                )
              else
                PlancheRegister(
                  children: [
                    for (final incident in incidents)
                      IncidentCard(
                        incident,
                        now: now,
                        onTap: () => unawaited(
                          _open(
                            viewModel,
                            IncidentRoutes.detail,
                            arguments: ResourceArgs(incident.id),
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
