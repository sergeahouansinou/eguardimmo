import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'screens/organization_screen.dart';
import 'services/organization_service.dart';
import 'viewmodels/organization_viewmodel.dart';

Widget? agencyOrganizationPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencyOrganization => ProfileRouteGate(
        builder: (_) => AgencyGate(
          builder: (_, organization) => organizationPageFor(organization),
        ),
      ),
      _ => null,
    };

Widget organizationPageFor(String organization) => MultiProvider(
  key: ValueKey(organization),
  providers: [
    ChangeNotifierProvider(
      create: (c) =>
          OrganizationViewModel(c.read<OrganizationService>(), organization)
            ..load(),
    ),
  ],
  child: const OrganizationScreen(),
);
