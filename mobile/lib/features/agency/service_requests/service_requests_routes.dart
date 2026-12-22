import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/route_pages.dart';
import '../../../core/services/api_client.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../maintenance/services/maintenance_catalog_service.dart';
import '../services/agency_access_service.dart';
import '../services/agency_maintenance_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/agency_gate.dart';
import 'screens/request_detail_screen.dart';
import 'screens/request_form_screen.dart';
import 'screens/service_requests_screen.dart';
import 'service_requests_route_names.dart';
import 'services/service_requests_service.dart';
import 'viewmodels/request_detail_viewmodel.dart';
import 'viewmodels/request_form_viewmodel.dart';
import 'viewmodels/requests_list_viewmodel.dart';

Widget? serviceRequestsPage(String? name, Object? arguments) => switch (name) {
  ServiceRequestRoutes.list => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) => RequestsListViewModel(
          c.read<ServiceRequestsService>(),
          organization,
        )..load(),
      ),
    ],
    (_) => const ServiceRequestsScreen(),
  ),
  ServiceRequestRoutes.detail => resourcePage(arguments, _detail),
  ServiceRequestRoutes.form => _page(
    (organization) => [
      ChangeNotifierProvider(
        create: (c) => RequestFormViewModel(
          c.read<MaintenanceCatalogService>(),
          c.read<AgencyMaintenanceService>(),
          c.read<ServiceRequestsService>(),
          organization,
        )..load(),
      ),
    ],
    (organization) => RequestFormScreen(organization: organization),
  ),
  _ => null,
};

Widget _detail(String id) => _page(
  (organization) => [
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) => RequestDetailViewModel(
        c.read<AgencyMaintenanceService>(),
        c.read<MaintenanceCatalogService>(),
        organization,
        id,
      )..load(),
    ),
  ],
  (_) => const RequestDetailScreen(),
);

Widget _page(
  List<SingleChildWidget> Function(String organization) providers,
  Widget Function(String organization) child,
) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (context, organization) => MultiProvider(
      key: ValueKey(organization),
      providers: [
        Provider(create: (c) => MaintenanceCatalogService(c.read<ApiClient>())),
        Provider(
          create: (c) => ServiceRequestsService(
            c.read<ApiClient>(),
            c.read<MaintenanceCatalogService>(),
          ),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
                ..load(),
        ),
        ...providers(organization),
      ],
      child: child(organization),
    ),
  ),
);
