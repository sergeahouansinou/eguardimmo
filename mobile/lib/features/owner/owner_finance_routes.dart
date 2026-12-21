import 'package:flutter/widgets.dart';

import '../../core/routes/app_routes.dart';
import 'screens/payouts_screen.dart';
import 'screens/statement_screen.dart';
import 'viewmodels/owner_lists_viewmodels.dart';
import 'viewmodels/owner_statement_viewmodel.dart';
import 'widgets/owner_route_page.dart';

/// Écrans 201 à 204 : relevés de gestion, virements et leurs fiches.
Widget? ownerFinancePage(String? name, Object? arguments) => switch (name) {
  RouteName.ownerPayouts => ownerRoutePage(
    create: (c, access) =>
        OwnerPayoutsViewModel(ownerService(c), access.agencyId)..load(),
    child: const OwnerPayoutsScreen(),
  ),
  RouteName.ownerStatement => ownerRoutePage(
    create: (c, access) => OwnerStatementViewModel(
      ownerService(c),
      access.agencyId,
      clock: ownerClock(c).now,
    )..load(),
    child: const OwnerStatementScreen(),
  ),
  _ => null,
};
