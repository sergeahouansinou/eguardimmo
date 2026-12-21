import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../display/agency_display_specs.dart';
import '../models/agency_intervention.dart';
import '../services/agency_maintenance_service.dart';
import '../widgets/agency_gate.dart';
import 'screens/emergency_screen.dart';
import 'screens/interventions_screen.dart';
import 'screens/maintenance_home_screen.dart';
import 'screens/new_intervention_screen.dart';
import 'screens/quote_submission_screen.dart';
import 'screens/quotes_screen.dart';
import 'screens/tenant_requests_screen.dart';
import 'services/agency_interventions_service.dart';
import 'services/maintenance_catalog_service.dart';
import 'viewmodels/emergency_form_viewmodel.dart';
import 'viewmodels/emergency_viewmodel.dart';
import 'viewmodels/interventions_list_viewmodel.dart';
import 'viewmodels/new_intervention_viewmodel.dart';
import 'viewmodels/quotes_viewmodel.dart';

Widget _page({
  required List<SingleChildWidget> Function(String organization) providers,
  required Widget Function(String organization) child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider(
          create: (c) => AgencyInterventionsService(c.read<ApiClient>()),
        ),
        Provider(create: (c) => MaintenanceCatalogService(c.read<ApiClient>())),
        ...providers(organization),
      ],
      child: child(organization),
    ),
  ),
);

SingleChildWidget _list(
  String organization, {
  String? origin,
  InterventionStatus? status,
}) => ChangeNotifierProvider(
  create: (c) => AgencyInterventionsViewModel(
    c.read<AgencyInterventionsService>(),
    organization,
    origin: origin,
    fixedStatus: status,
  )..load(),
);

SingleChildWidget get _display => ChangeNotifierProvider(
  create: (_) =>
      ListDisplayController<AgencyIntervention>(interventionsDisplay)..load(),
);

Widget? maintenancePage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyMaintenanceHome => _page(
    providers: (organization) => [_list(organization)],
    child: (_) => const MaintenanceHomeScreen(),
  ),
  RouteName.agencyInterventions => _page(
    providers: (organization) => [_list(organization), _display],
    child: (_) => const AgencyInterventionsScreen(),
  ),
  RouteName.agencyTenantRequests => _page(
    providers: (organization) => [
      _list(
        organization,
        origin: 'tenant',
        status: InterventionStatus.reported,
      ),
      _display,
    ],
    child: (_) => const TenantRequestsScreen(),
  ),
  RouteName.agencyInterventionNew => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) => NewInterventionViewModel(
          c.read<MaintenanceCatalogService>(),
          c.read<AgencyMaintenanceService>(),
          organization,
        )..load(),
      ),
    ],
    child: (organization) => NewInterventionScreen(organization: organization),
  ),
  RouteName.agencyEmergency => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) => EmergencyFormViewModel(
          c.read<MaintenanceCatalogService>(),
          organization,
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => EmergencyViewModel(
          c.read<AgencyMaintenanceService>(),
          organization,
        ),
      ),
    ],
    child: (organization) => EmergencyScreen(organization: organization),
  ),
  RouteName.agencyQuotes => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) => QuotesViewModel(
          c.read<AgencyInterventionsService>(),
          c.read<MaintenanceCatalogService>(),
          organization,
        )..load(),
      ),
    ],
    child: (_) => const QuotesScreen(),
  ),
  RouteName.agencyQuoteSubmission => resourcePage(
    arguments,
    (id) => _page(
      providers: (organization) => [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => QuoteSubmissionViewModel(
            c.read<AgencyInterventionsService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      child: (_) => const QuoteSubmissionScreen(),
    ),
  ),
  _ => null,
};
