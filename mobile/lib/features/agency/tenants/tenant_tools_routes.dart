import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/app_clock.dart';
import '../../../core/services/attachment_picker.dart';
import '../properties/services/properties_service.dart';
import '../properties/services/units_service.dart';
import '../widgets/scoped_agency_page.dart';
import 'choice/screens/property_choice_screen.dart';
import 'choice/services/property_choice_service.dart';
import 'choice/viewmodels/property_choice_viewmodel.dart';
import 'import/screens/tenant_import_screen.dart';
import 'import/services/party_import_service.dart';
import 'import/viewmodels/tenant_import_viewmodel.dart';
import 'models/opening_balance_args.dart';
import 'opening/screens/opening_balance_screen.dart';
import 'opening/services/opening_balance_service.dart';
import 'opening/viewmodels/opening_balance_viewmodel.dart';

Widget? agencyTenantToolsPage(String? name, Object? arguments) =>
    switch (name) {
      RouteName.agencyTenantImport => scopedAgencyPage(
        providers: (context, organization) => [
          ChangeNotifierProvider(
            create: (_) => TenantImportViewModel(
              PartyImportService(context.read<ApiClient>()),
              context.read<AttachmentPicker>(),
              organization,
            ),
          ),
        ],
        child: const TenantImportScreen(),
      ),
      RouteName.agencyTenantOpeningBalance => switch (arguments) {
        final OpeningBalanceArgs args when args.isValid => scopedAgencyPage(
          providers: (context, organization) => [
            ChangeNotifierProvider(
              key: ValueKey(args),
              create: (_) => OpeningBalanceViewModel(
                OpeningBalanceService(context.read<ApiClient>()),
                organization,
                args.leaseId,
                context.read<AppClock>(),
              )..load(),
            ),
          ],
          child: const OpeningBalanceScreen(),
        ),
        _ => const RouteErrorScreen(),
      },
      RouteName.agencyLeasePropertyChoice => scopedAgencyPage(
        providers: (context, organization) => [
          ChangeNotifierProvider(
            create: (_) => PropertyChoiceViewModel(
              PropertyChoiceService(
                PropertiesService(context.read<ApiClient>()),
                UnitsService(context.read<ApiClient>()),
              ),
              organization,
            )..load(),
          ),
        ],
        child: const PropertyChoiceScreen(),
      ),
      _ => null,
    };
