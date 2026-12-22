import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/services/api_client.dart';
import '../properties/services/units_service.dart';
import '../properties/viewmodels/unit_list_viewmodel.dart';
import '../services/agency_access_service.dart';
import '../shared/agency_scope.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import 'screens/units_home_screen.dart';
import 'viewmodels/units_home_viewmodel.dart';

Widget? unitsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyUnitsHome => _home(),
  _ => null,
};

Widget _home() => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => UnitsService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) =>
          UnitListViewModel(c.read<UnitsService>(), organization)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => UnitsHomeViewModel(c.read<UnitsService>(), organization),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    ),
  ],
  child: const UnitsHomeScreen(),
);
