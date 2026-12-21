import 'package:flutter/widgets.dart';

import '../../core/routes/app_routes.dart';
import 'screens/owner_documents_screen.dart';
import 'viewmodels/owner_lists_viewmodels.dart';
import 'widgets/owner_route_page.dart';

/// Écrans 205 et 206 : documents et fiscalité.
Widget? ownerPapersPage(String? name, Object? arguments) => switch (name) {
  RouteName.ownerDocuments => ownerRoutePage(
    create: (c, access) =>
        OwnerDocumentsViewModel(ownerService(c), access.agencyId)..load(),
    child: const OwnerDocumentsScreen(),
  ),
  _ => null,
};
