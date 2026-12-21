import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../core/config/app_config.dart';
import '../../core/display/list_display_controller.dart';
import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/routes/route_error_screen.dart';
import '../../core/routes/route_pages.dart';
import '../../core/services/app_clock.dart';
import '../account/screens/account_screen.dart';
import '../profiles/widgets/profile_route_gate.dart';
import 'display/agency_display_specs.dart';
import 'home/services/agency_home_service.dart';
import 'home/viewmodels/agency_home_viewmodels.dart';
import 'menu/agency_menu_screen.dart';
import 'models/agency_intervention.dart';
import 'models/portfolio.dart';
import 'models/unpaid_item.dart';
import 'recovery/recovery_routes.dart';
import 'screens/agency_home_screen.dart';
import 'screens/intervention_detail_screen.dart';
import 'screens/interventions_screen.dart';
import 'screens/lease_detail_screen.dart';
import 'screens/portfolio_screen.dart';
import 'screens/property_detail_screen.dart';
import 'screens/unpaid_detail_screen.dart';
import 'screens/unpaid_screen.dart';
import 'services/agency_access_service.dart';
import 'services/agency_maintenance_service.dart';
import 'services/agency_service.dart';
import 'tenants/tenants_routes.dart';
import 'viewmodels/agency_access_viewmodels.dart';
import 'viewmodels/agency_intervention_viewmodel.dart';
import 'viewmodels/agency_viewmodels.dart';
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
  RouteName.agencyProperty => _item<AgencyProperty>(
    arguments,
    (property) => ProfileRouteGate(
      builder: (_) => AgencyGate(
        builder: (_, _) => PropertyDetailScreen(property: property),
      ),
    ),
  ),
  RouteName.agencyLease => _item<AgencyLease>(
    arguments,
    (lease) => ProfileRouteGate(
      builder: (_) =>
          AgencyGate(builder: (_, _) => LeaseDetailScreen(lease: lease)),
    ),
  ),
  RouteName.agencyInterventions => _page(
    providers: (service, organization) => [
      ChangeNotifierProvider(
        create: (_) =>
            AgencyInterventionsViewModel(service, organization)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<AgencyIntervention>(interventionsDisplay)
              ..load(),
      ),
    ],
    child: const AgencyInterventionsScreen(),
  ),
  RouteName.agencyIntervention => resourcePage(arguments, _intervention),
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
  _ => null,
  _ =>
    agencyRecoveryPage(name, arguments) ?? agencyTenantsPage(name, arguments),
};

Widget _item<T extends Object>(
  Object? arguments,
  Widget Function(T item) build,
) => switch (arguments) {
  ItemArgs<T>(:final item) => build(item),
  _ => const RouteErrorScreen(),
};

Widget _intervention(String id) => _page(
  providers: (service, organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => AgencyInterventionViewModel(
        c.read<AgencyMaintenanceService>(),
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => AgencySuppliersViewModel(
        c.read<AgencyMaintenanceService>(),
        organization,
      ),
    ),
  ],
  child: const InterventionDetailScreen(),
);
