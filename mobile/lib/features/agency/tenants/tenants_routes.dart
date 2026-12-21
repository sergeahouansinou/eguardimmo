import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../recovery/services/recovery_service.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/scoped_agency_page.dart';
import 'display/tenant_display_specs.dart';
import 'models/tenant_summary.dart';
import 'screens/tenant_detail_screen.dart';
import 'screens/tenant_form_screen.dart';
import 'screens/tenants_screen.dart';
import 'services/tenants_service.dart';
import 'viewmodels/tenants_viewmodels.dart';

ChangeNotifierProvider<AgencyAccessViewModel> _access(String organization) =>
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    );

Widget? agencyTenantsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyTenantsHome => scopedAgencyPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        create: (_) => TenantsViewModel(
          context.read<TenantsService>(),
          context.read<RecoveryService>(),
          organization,
        )..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<TenantSummary>(tenantsDisplay)..load(),
      ),
      _access(organization),
    ],
    child: const TenantsScreen(),
  ),
  RouteName.agencyTenant => switch (arguments) {
    final ResourceArgs args when args.isValid => scopedAgencyPage(
      providers: (context, organization) => [
        ChangeNotifierProvider(
          key: ValueKey(args.id),
          create: (_) => TenantDetailViewModel(
            context.read<TenantsService>(),
            context.read<RecoveryService>(),
            organization,
            args.id,
          )..load(),
        ),
        _access(organization),
      ],
      child: TenantDetailScreen(initialTab: args.tab),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyTenantNew => scopedAgencyPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        create: (_) => TenantFormViewModel(
          context.read<TenantsService>(),
          organization,
          null,
        )..load(),
      ),
    ],
    child: const TenantFormScreen(),
  ),
  RouteName.agencyTenantEdit => switch (arguments) {
    final ResourceArgs args when args.isValid => scopedAgencyPage(
      providers: (context, organization) => [
        ChangeNotifierProvider(
          key: ValueKey(args.id),
          create: (_) => TenantFormViewModel(
            context.read<TenantsService>(),
            organization,
            args.id,
          )..load(),
        ),
      ],
      child: const TenantFormScreen(),
    ),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};
