import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../core/config/app_config.dart';
import '../../core/display/list_display_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/routes/route_error_screen.dart';
import '../../core/services/app_clock.dart';
import '../account/screens/account_screen.dart';
import '../profiles/widgets/profile_route_gate.dart';
import 'compliance/compliance_routes.dart';
import 'contracts/contracts_routes.dart';
import 'display/agency_display_specs.dart';
import 'documents/documents_routes.dart';
import 'home/services/agency_home_service.dart';
import 'home/viewmodels/agency_home_viewmodels.dart';
import 'housekeeping/housekeeping_routes.dart';
import 'incidents/incidents_routes.dart';
import 'inspections/inspections_routes.dart';
import 'leads/leads_routes.dart';
import 'leases/leases_routes.dart';
import 'maintenance/detail/intervention_detail_routes.dart';
import 'maintenance/maintenance_routes.dart';
import 'mandates/mandates_routes.dart';
import 'menu/agency_menu_screen.dart';
import 'models/portfolio.dart';
import 'models/unpaid_item.dart';
import 'places/places_routes.dart';
import 'planning/planning_routes.dart';
import 'properties/properties_routes.dart';
import 'properties/property_extras_routes.dart';
import 'recovery/recovery_routes.dart';
import 'reports/reports_routes.dart';
import 'reservations/reservations_routes.dart';
import 'screens/agency_home_screen.dart';
import 'screens/portfolio_screen.dart';
import 'screens/unpaid_detail_screen.dart';
import 'screens/unpaid_screen.dart';
import 'services/agency_access_service.dart';
import 'services/agency_service.dart';
import 'stock/stock_routes.dart';
import 'suppliers/suppliers_routes.dart';
import 'tenants/tenants_routes.dart';
import 'units/units_routes.dart';
import 'viewmodels/agency_access_viewmodels.dart';
import 'viewmodels/agency_viewmodels.dart';
import 'visits/visits_routes.dart';
import 'widgets/agency_gate.dart';

Widget _page({
  required List<SingleChildWidget> Function(
    AgencyService service,
    String organization,
  )
  providers,
  required Widget child,
}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: providers(context.read<AgencyService>(), organization),
      child: child,
    ),
  ),
);

Widget? agencyPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyHome => _page(
    providers: (service, organization) => [
      ChangeNotifierProvider(
        create: (_) => AgencyKpisViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) => AgencyPayoutsViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) => AgencyAlertsViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) => UnpaidViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (context) =>
            ParkHealthViewModel(context.read<AgencyHomeService>(), organization)
              ..load(),
      ),
      ChangeNotifierProvider(
        create: (context) => LandlordCountersViewModel(
          context.read<AgencyHomeService>(),
          organization,
          clock: context.read<AppClock>().now,
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (context) => MonthSpendViewModel(
          context.read<AgencyHomeService>(),
          organization,
          clock: context.read<AppClock>().now,
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (context) => WeekViewModel(
          context.read<AgencyHomeService>(),
          organization,
          clock: context.read<AppClock>().now,
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (context) =>
            LiveViewModel(context.read<AgencyHomeService>(), organization)
              ..load(),
      ),
      ChangeNotifierProvider(
        create: (context) => MessagingUnreadViewModel(
          context.read<AgencyHomeService>(),
          organization,
        )..load(),
      ),
    ],
    child: const AgencyHomeScreen(),
  ),
  RouteName.agencyUnpaid => _page(
    providers: (service, organization) => [
      ChangeNotifierProvider(
        create: (_) => UnpaidViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) => ListDisplayController<UnpaidItem>(unpaidDisplay)..load(),
      ),
    ],
    child: const UnpaidScreen(),
  ),
  RouteName.agencyUnpaidItem => _item<UnpaidItem>(
    arguments,
    (item) => _page(
      providers: (service, organization) => [
        ChangeNotifierProvider(
          create: (_) => UnpaidViewModel(service, organization),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
      ],
      child: UnpaidDetailScreen(item: item),
    ),
  ),
  RouteName.agencyPortfolio => _page(
    providers: (service, organization) => [
      ChangeNotifierProvider(
        create: (_) => AgencyPropertiesViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) => AgencyLeasesViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<AgencyProperty>(propertiesDisplay)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<AgencyLease>(leasesDisplay)..load(),
      ),
    ],
    child: const PortfolioScreen(),
  ),
  RouteName.agencyAccount => ProfileRouteGate(
    builder: (_) => const AccountScreen(
      config: AppConfig.current,
      fallbackRoute: RouteName.agencyMenu,
    ),
  ),
  RouteName.agencyMenu => ProfileRouteGate(
    builder: (_) => AgencyGate(builder: (_, _) => const AgencyMenuScreen()),
  ),
  _ =>
    propertiesPage(name, arguments) ??
        propertyExtrasPage(name, arguments) ??
        unitsPage(name, arguments) ??
        placesPage(name, arguments) ??
        stockPage(name, arguments) ??
        leasesPage(name, arguments) ??
        visitsPage(name, arguments) ??
        agencyRecoveryPage(name, arguments) ??
        agencyTenantsPage(name, arguments) ??
        maintenancePage(name, arguments) ??
        interventionDetailPage(name, arguments) ??
        suppliersPage(name, arguments) ??
        contractsPage(name, arguments) ??
        planningPage(name, arguments) ??
        housekeepingPage(name, arguments) ??
        incidentsPage(name, arguments) ??
        agencyDocumentsPage(name, arguments) ??
        agencyCompliancePage(name, arguments) ??
        agencyInspectionsPage(name, arguments) ??
        agencyMandatesPage(name, arguments) ??
        agencyLeadsPage(name, arguments) ??
        agencyReservationsPage(name, arguments) ??
        agencyReportsPage(name, arguments),
};

Widget _item<T extends Object>(
  Object? arguments,
  Widget Function(T item) build,
) => switch (arguments) {
  ItemArgs<T>(:final item) => build(item),
  _ => const RouteErrorScreen(),
};
