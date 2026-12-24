import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_pages.dart';
import '../../core/services/api_client.dart';
import 'screens/owner_home_screen.dart';
import 'screens/properties_screen.dart';
import 'screens/property_screen.dart';
import 'services/owner_papers_service.dart';
import 'viewmodels/owner_home_viewmodel.dart';
import 'viewmodels/owner_lists_viewmodels.dart';
import 'viewmodels/owner_property_viewmodel.dart';
import 'widgets/owner_route_page.dart';

/// Écrans 198 à 200 : accueil, biens, fiche d'un bien.
Widget? ownerHomePage(String? name, Object? arguments) => switch (name) {
  RouteName.ownerHome => ownerRoutePage(
    create: (c, access) =>
        OwnerHomeViewModel(ownerService(c), access.agencyId)..load(),
    child: const OwnerHomeScreen(),
  ),
  RouteName.ownerProperties => ownerRoutePage(
    create: (c, access) =>
        OwnerPropertiesViewModel(ownerService(c), access.agencyId)..load(),
    child: const OwnerPropertiesScreen(),
  ),
  RouteName.ownerProperty => resourcePage(
    arguments,
    (id) => ownerRoutePage(
      create: (c, access) =>
          OwnerPropertyViewModel(ownerService(c), access.agencyId, id)..load(),
      child: Provider<OwnerPapersService>(
        create: (c) => OwnerPapersService(c.read<ApiClient>()),
        child: const OwnerPropertyScreen(),
      ),
    ),
  ),
  _ => null,
};
