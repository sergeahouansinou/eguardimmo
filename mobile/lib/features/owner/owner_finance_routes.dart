import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_pages.dart';
import '../../core/services/api_client.dart';
import '../../core/services/file_sharer.dart';
import 'screens/payout_screen.dart';
import 'screens/payouts_screen.dart';
import 'screens/report_screen.dart';
import 'screens/reports_screen.dart';
import 'services/owner_finance_service.dart';
import 'viewmodels/payout_viewmodel.dart';
import 'viewmodels/payouts_viewmodel.dart';
import 'viewmodels/report_list_viewmodel.dart';
import 'viewmodels/report_pdf_viewmodel.dart';
import 'viewmodels/report_viewmodel.dart';
import 'widgets/owner_route_page.dart';

OwnerFinanceService _service(BuildContext c) =>
    OwnerFinanceService(c.read<ApiClient>());

Widget _withPdf(Widget child) => ChangeNotifierProvider(
  create: (c) => ReportPdfViewModel(_service(c), c.read<FileSharer>()),
  child: child,
);

/// Écrans 201 à 204 : relevés de gestion, virements et leurs fiches.
Widget? ownerFinancePage(String? name, Object? arguments) => switch (name) {
  RouteName.ownerStatement => ownerRoutePage(
    create: (c, access) =>
        ReportsViewModel(_service(c), access.agencyId, clock: ownerClock(c).now)
          ..load(),
    child: _withPdf(const ReportsScreen()),
  ),
  RouteName.ownerStatementDetail => resourcePage(
    arguments,
    (id) => ownerRoutePage(
      create: (c, access) => ReportViewModel(_service(c), id)..load(),
      child: _withPdf(const ReportScreen()),
    ),
  ),
  RouteName.ownerPayouts => ownerRoutePage(
    create: (c, access) =>
        PayoutsViewModel(_service(c), access.agencyId, access.accessId)..load(),
    child: const OwnerPayoutsScreen(),
  ),
  RouteName.ownerPayout => resourcePage(
    arguments,
    (id) => ownerRoutePage(
      create: (c, access) =>
          PayoutViewModel(_service(c), access.agencyId, id)..load(),
      child: const OwnerPayoutScreen(),
    ),
  ),
  _ => null,
};
