import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../display/agency_display_specs.dart';
import '../equipment/equipment_routes.dart';
import '../equipment/services/equipment_service.dart';
import '../maintenance_plans/maintenance_plans_routes.dart';
import '../maintenance_plans/services/maintenance_plans_service.dart';
import '../models/agency_intervention.dart';
import '../planning/services/planning_lookup_service.dart';
import '../service_requests/service_requests_routes.dart';
import '../services/agency_access_service.dart';
import '../services/agency_maintenance_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'maintenance_route_names.dart';
import 'screens/emergency_screen.dart';
import 'screens/interventions_screen.dart';
import 'screens/journal_detail_screen.dart';
import 'screens/maintenance_new_screen.dart';
import 'screens/maintenance_screen.dart';
import 'screens/quote_submission_screen.dart';
import 'screens/quotes_screen.dart';
import 'services/agency_interventions_service.dart';
import 'services/maintenance_board_service.dart';
import 'services/maintenance_catalog_service.dart';
import 'services/maintenance_references_service.dart';
import 'viewmodels/emergency_form_viewmodel.dart';
import 'viewmodels/emergency_viewmodel.dart';
import 'viewmodels/interventions_list_viewmodel.dart';
import 'viewmodels/journal_detail_viewmodel.dart';
import 'viewmodels/maintenance_board_viewmodel.dart';
import 'viewmodels/maintenance_new_viewmodel.dart';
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
        Provider(create: (c) => EquipmentService(c.read<ApiClient>())),
        Provider(create: (c) => MaintenancePlansService(c.read<ApiClient>())),
        Provider(create: (c) => MaintenanceBoardService(c.read<ApiClient>())),
        Provider(
          create: (c) => MaintenanceReferencesService(c.read<ApiClient>()),
        ),
        Provider(create: (c) => PlanningLookupService(c.read<ApiClient>())),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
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
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) => MaintenanceBoardViewModel(
          c.read<MaintenanceBoardService>(),
          c.read<EquipmentService>(),
          c.read<MaintenancePlansService>(),
          c.read<MaintenanceCatalogService>(),
          organization,
        )..load(),
      ),
    ],
    child: (_) => const MaintenanceScreen(),
  ),
  MaintenanceRoutes.journalDetail => resourcePage(
    arguments,
    (id) => _page(
      providers: (organization) => [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => JournalDetailViewModel(
            c.read<AgencyMaintenanceService>(),
            c.read<MaintenanceCatalogService>(),
            c.read<AppClock>(),
            organization,
            id,
          )..load(),
        ),
      ],
      child: (_) => const JournalDetailScreen(),
    ),
  ),
  RouteName.agencyInterventions => _page(
    providers: (organization) => [_list(organization), _display],
    child: (_) => const AgencyInterventionsScreen(),
  ),
  RouteName.agencyInterventionNew => _page(
    providers: (organization) => [
      ChangeNotifierProvider(
        create: (c) => MaintenanceNewViewModel(
          c.read<MaintenanceCatalogService>(),
          c.read<MaintenanceReferencesService>(),
          c.read<PlanningLookupService>(),
          c.read<EquipmentService>(),
          c.read<MaintenancePlansService>(),
          c.read<AgencyMaintenanceService>(),
          c.read<AppClock>(),
          organization,
        )..load(),
      ),
    ],
    child: (_) => const MaintenanceNewScreen(),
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
  _ =>
    equipmentPage(name, arguments) ??
        maintenancePlansPage(name, arguments) ??
        serviceRequestsPage(name, arguments),
};
