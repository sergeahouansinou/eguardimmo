import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/services/api_client.dart';
import '../../core/services/file_sharer.dart';
import 'screens/owner_documents_screen.dart';
import 'screens/owner_tax_screen.dart';
import 'services/owner_papers_service.dart';
import 'viewmodels/owner_documents_viewmodel.dart';
import 'viewmodels/owner_tax_viewmodel.dart';
import 'widgets/owner_route_page.dart';

OwnerPapersService _papers(BuildContext c) =>
    OwnerPapersService(c.read<ApiClient>());

/// Écrans 205 et 206 : documents et fiscalité.
Widget? ownerPapersPage(String? name, Object? arguments) => switch (name) {
  RouteName.ownerDocuments => ownerRoutePage(
    create: (c, access) => OwnerPaperDocumentsViewModel(
      _papers(c),
      access.agencyId,
      sharer: c.read<FileSharer>(),
    )..load(),
    child: const OwnerDocumentsScreen(),
  ),
  RouteName.ownerTax => ownerRoutePage(
    create: (c, access) => OwnerTaxViewModel(
      _papers(c),
      access.agencyId,
      sharer: c.read<FileSharer>(),
    )..load(),
    child: const OwnerTaxScreen(),
  ),
  _ => null,
};
