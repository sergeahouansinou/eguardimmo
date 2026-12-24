import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'housekeeping_route_names.dart';
import 'screens/cleaning_form_screen.dart';
import 'screens/cleaning_task_screen.dart';
import 'screens/entretiens_screen.dart';
import 'screens/menage_screen.dart';
import 'services/housekeeping_lookup_service.dart';
import 'services/housekeeping_service.dart';
import 'viewmodels/cleaning_form_viewmodel.dart';
import 'viewmodels/cleaning_task_viewmodel.dart';
import 'viewmodels/housekeeping_overview_viewmodel.dart';

Widget? housekeepingPage(String? name, Object? arguments) => switch (name) {
  HousekeepingRoutes.menage => _page(
    (organization) => [_overview(organization)],
    const MenageScreen(),
  ),
  HousekeepingRoutes.entretiens => _page(
    (organization) => [_overview(organization)],
    const EntretiensScreen(),
  ),
  HousekeepingRoutes.task => resourcePage(arguments, _task),
  HousekeepingRoutes.form => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) => CleaningFormViewModel(
          c.read<HousekeepingService>(),
          c.read<HousekeepingLookupService>(),
          c.read<AppClock>(),
          organization,
        )..load(),
      ),
    ],
    const CleaningFormScreen(),
  ),
  _ => null,
};

const Map<String, String> housekeepingParents = {
  HousekeepingRoutes.menage: RouteName.agencyHome,
  HousekeepingRoutes.entretiens: RouteName.agencyHome,
  HousekeepingRoutes.task: HousekeepingRoutes.menage,
  HousekeepingRoutes.form: HousekeepingRoutes.menage,
};

SingleChildWidget _overview(String organization) => ChangeNotifierProvider(
  create: (c) =>
      HousekeepingOverviewViewModel(c.read<HousekeepingService>(), organization)
        ..load(),
);

Widget _task(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) =>
          CleaningTaskViewModel(c.read<HousekeepingService>(), organization, id)
            ..load(),
    ),
  ],
  const CleaningTaskScreen(),
);

Widget _page(
  List<SingleChildWidget> Function(String organization) providers,
  Widget child,
) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider<HousekeepingService>(
          create: (c) => HousekeepingService(c.read<ApiClient>()),
        ),
        Provider<HousekeepingLookupService>(
          create: (c) => HousekeepingLookupService(c.read<ApiClient>()),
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
