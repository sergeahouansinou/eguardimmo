import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../planning/services/planning_lookup_service.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'incidents_route_names.dart';
import 'screens/incident_detail_screen.dart';
import 'screens/incident_form_screen.dart';
import 'screens/incidents_screen.dart';
import 'services/incidents_service.dart';
import 'viewmodels/incident_detail_viewmodel.dart';
import 'viewmodels/incident_form_viewmodel.dart';
import 'viewmodels/incidents_list_viewmodel.dart';

Widget? incidentsPage(String? name, Object? arguments) => switch (name) {
  IncidentRoutes.list => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) =>
            IncidentsListViewModel(c.read<IncidentsService>(), organization)
              ..load(),
      ),
    ],
    const IncidentsScreen(),
  ),
  IncidentRoutes.detail => resourcePage(arguments, _detail),
  IncidentRoutes.form => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) =>
            IncidentFormViewModel(c.read<IncidentsService>(), organization)
              ..load(),
      ),
    ],
    const IncidentFormScreen(),
  ),
  _ => null,
};

Widget _detail(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => IncidentDetailViewModel(
        c.read<IncidentsService>(),
        c.read<PlanningLookupService>(),
        organization,
        id,
      )..load(),
    ),
  ],
  const IncidentDetailScreen(),
);

Widget _page(
  List<SingleChildWidget> Function(String organization) providers,
  Widget child,
) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider<IncidentsService>(
          create: (c) => IncidentsService(c.read<ApiClient>()),
        ),
        Provider<PlanningLookupService>(
          create: (c) => PlanningLookupService(c.read<ApiClient>()),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
        ...providers(organization),
      ],
      child: child,
    ),
  ),
);
