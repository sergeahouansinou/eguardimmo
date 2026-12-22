import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'maintenance_plans_route_names.dart';
import 'screens/plan_screen.dart';
import 'services/maintenance_plans_service.dart';
import 'viewmodels/plan_detail_viewmodel.dart';

Widget? maintenancePlansPage(String? name, Object? arguments) => switch (name) {
  MaintenancePlanRoutes.detail => resourcePage(arguments, _detail),
  _ => null,
};

Widget _detail(String id) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider<MaintenancePlansService>(
          create: (c) => MaintenancePlansService(c.read<ApiClient>()),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => PlanDetailViewModel(
            c.read<MaintenancePlansService>(),
            organization,
            id,
          )..load(),
        ),
      ],
      child: const PlanScreen(),
    ),
  ),
);
