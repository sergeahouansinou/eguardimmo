import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_pages.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'agencies/screens/agencies_screen.dart';
import 'agencies/screens/agency_edit_screen.dart';
import 'agencies/screens/agency_new_screen.dart';
import 'agencies/screens/ownership_transfer_screen.dart';
import 'agencies/viewmodels/agencies_viewmodel.dart';
import 'agencies/viewmodels/agency_creation_viewmodel.dart';
import 'agencies/viewmodels/ownership_transfer_viewmodel.dart';
import 'services/organization_service.dart';
import 'viewmodels/organization_viewmodel.dart';

Widget? agencyAgenciesPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyAgencies => _gated(
    (_) => ChangeNotifierProvider(
      create: (c) => AgenciesViewModel(c.read<OrganizationService>())..load(),
      child: const AgenciesScreen(),
    ),
  ),
  RouteName.agencyAgencyNew => _gated(
    (_) => ChangeNotifierProvider(
      create: (c) => AgencyCreationViewModel(c.read<OrganizationService>()),
      child: const AgencyNewScreen(),
    ),
  ),
  RouteName.agencyAgencyEdit => resourcePage(
    arguments,
    (id) => _gated((_) => _organizationScope(id, const AgencyEditScreen())),
  ),
  RouteName.agencyTransfer => _gated(
    (organization) => _organizationScope(
      organization,
      ChangeNotifierProvider(
        create: (_) => OwnershipTransferViewModel(),
        child: const OwnershipTransferScreen(),
      ),
    ),
  ),
  _ => null,
};

Widget _gated(Widget Function(String organization) page) => ProfileRouteGate(
  builder: (_) => AgencyGate(builder: (_, organization) => page(organization)),
);

Widget _organizationScope(String organization, Widget child) =>
    ChangeNotifierProvider(
      key: ValueKey(organization),
      create: (c) =>
          OrganizationViewModel(c.read<OrganizationService>(), organization)
            ..load(),
      child: child,
    );
