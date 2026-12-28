import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../documents/services/agency_documents_service.dart';
import '../recovery/services/recovery_service.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/scoped_agency_page.dart';
import 'models/tenant_form_values.dart';
import 'screens/tenant_detail_screen.dart';
import 'screens/tenant_form_screen.dart';
import 'screens/tenant_receipts_screen.dart';
import 'screens/tenants_screen.dart';
import 'services/tenant_documents_service.dart';
import 'services/tenants_service.dart';
import 'tenant_tools_routes.dart';
import 'viewmodels/tenant_form_viewmodel.dart';
import 'viewmodels/tenants_list_viewmodel.dart';
import 'viewmodels/tenants_viewmodels.dart';

ChangeNotifierProvider<AgencyAccessViewModel> _access(String organization) =>
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    );

Widget _tenantPage(
  Object? arguments,
  Widget Function(ResourceArgs args) screen,
) => switch (arguments) {
  final ResourceArgs args when args.isValid => scopedAgencyPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        key: ValueKey(args.id),
        create: (_) => TenantDetailViewModel(
          context.read<TenantsService>(),
          context.read<RecoveryService>(),
          TenantDocumentsService(
            AgencyDocumentsService(context.read<ApiClient>()),
          ),
          organization,
          args.id,
        )..load(),
      ),
      _access(organization),
    ],
    child: screen(args),
  ),
  _ => const RouteErrorScreen(),
};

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
      _access(organization),
    ],
    child: const TenantsScreen(),
  ),
  RouteName.agencyTenant => _tenantPage(
    arguments,
    (args) => TenantDetailScreen(initialTab: args.tab),
  ),
  RouteName.agencyTenantReceipts => _tenantPage(
    arguments,
    (_) => const TenantReceiptsScreen(),
  ),
  RouteName.agencyTenantNew => scopedAgencyPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        create: (_) => TenantFormViewModel(
          context.read<TenantsService>(),
          TenantDocumentsService(
            AgencyDocumentsService(context.read<ApiClient>()),
          ),
          organization,
          null,
          prefill: arguments is TenantFormValues ? arguments : null,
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
            TenantDocumentsService(
              AgencyDocumentsService(context.read<ApiClient>()),
            ),
            organization,
            args.id,
          )..load(),
        ),
      ],
      child: const TenantFormScreen(),
    ),
    _ => const RouteErrorScreen(),
  },
  _ => agencyTenantToolsPage(name, arguments),
};
