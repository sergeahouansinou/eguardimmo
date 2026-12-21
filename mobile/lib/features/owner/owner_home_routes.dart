import 'package:flutter/widgets.dart';

import '../../core/routes/app_routes.dart';
import 'screens/owner_home_screen.dart';
import 'screens/properties_screen.dart';
import 'viewmodels/owner_home_viewmodel.dart';
import 'viewmodels/owner_lists_viewmodels.dart';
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
  _ => null,
};
