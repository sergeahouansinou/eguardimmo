import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_pages.dart';
import '../../../profiles/widgets/profile_route_gate.dart';
import '../../screens/intervention_detail_screen.dart';
import '../../services/agency_access_service.dart';
import '../../services/agency_maintenance_service.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../../viewmodels/agency_intervention_viewmodel.dart';
import '../../widgets/agency_gate.dart';

Widget? interventionDetailPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencyIntervention => resourcePage(arguments, _intervention),
      _ => null,
    };

Widget _intervention(String id) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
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
    ),
  ),
);
