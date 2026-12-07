import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/routes/route_pages.dart';
import '../../core/security/payment_redirect_policy.dart';
import '../../core/services/file_sharer.dart';
import '../../core/services/payment_sheet.dart';
import '../profiles/widgets/profile_route_gate.dart';
import 'screens/documents_screen.dart';
import 'screens/installment_screen.dart';
import 'screens/lease_screen.dart';
import 'screens/leases_screen.dart';
import 'screens/new_request_screen.dart';
import 'screens/pay_rent_screen.dart';
import 'screens/rent_screen.dart';
import 'screens/request_detail_screen.dart';
import 'screens/requests_screen.dart';
import 'screens/tenant_home_screen.dart';
import 'services/tenant_leases_service.dart';
import 'services/tenant_maintenance_service.dart';
import 'services/tenant_payments_service.dart';
import 'services/tenant_rent_service.dart';
import 'viewmodels/installment_detail_viewmodel.dart';
import 'viewmodels/installments_viewmodel.dart';
import 'viewmodels/new_request_viewmodel.dart';
import 'viewmodels/pay_rent_viewmodel.dart';
import 'viewmodels/rent_history_viewmodels.dart';
import 'viewmodels/requests_viewmodel.dart';
import 'viewmodels/tenant_downloads_viewmodel.dart';
import 'viewmodels/tenant_leases_viewmodels.dart';

Widget _page({
  required List<SingleChildWidget> providers,
  required Widget child,
}) => ProfileRouteGate(
  builder: (_) => MultiProvider(providers: providers, child: child),
);

TenantDownloadsViewModel _downloads(BuildContext c) => TenantDownloadsViewModel(
  c.read<TenantRentService>(),
  c.read<TenantLeasesService>(),
  c.read<FileSharer>(),
);

Widget? tenantPage(String? name, Object? arguments) => switch (name) {
  RouteName.tenantHome => _page(
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            InstallmentsViewModel(c.read<TenantRentService>())..load(),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            TenantLeasesViewModel(c.read<TenantLeasesService>())..load(),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            RequestsViewModel(c.read<TenantMaintenanceService>())..load(),
      ),
    ],
    child: const TenantHomeScreen(),
  ),
  RouteName.tenantLeases => _page(
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            TenantLeasesViewModel(c.read<TenantLeasesService>())..load(),
      ),
    ],
    child: const LeasesScreen(),
  ),
  RouteName.tenantLease => resourcePage(
    arguments,
    (id) => _page(
      providers: [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) =>
              TenantLeaseDetailViewModel(c.read<TenantLeasesService>(), id)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (c) =>
              InstallmentsViewModel(c.read<TenantRentService>())..load(),
        ),
      ],
      child: const LeaseScreen(),
    ),
  ),
  RouteName.tenantRent => _page(
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            InstallmentsViewModel(c.read<TenantRentService>())..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => PaymentsViewModel(c.read<TenantRentService>())..load(),
      ),
    ],
    child: const RentScreen(),
  ),
  RouteName.tenantInstallment => resourcePage(
    arguments,
    (id) => _page(
      providers: [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) =>
              InstallmentDetailViewModel(c.read<TenantRentService>(), id)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (c) => PaymentsViewModel(c.read<TenantRentService>())..load(),
        ),
        ChangeNotifierProvider(create: _downloads),
      ],
      child: const InstallmentScreen(),
    ),
  ),
  RouteName.tenantPayRent => resourcePage(
    arguments,
    (leaseId) => _page(
      providers: [
        ChangeNotifierProvider(
          key: ValueKey(leaseId),
          create: (c) => PayRentViewModel(
            c.read<TenantPaymentsService>(),
            leaseId,
            redirects: c.read<PaymentRedirectPolicy>(),
            sheet: c.read<PaymentSheet>(),
          )..load(),
        ),
      ],
      child: const PayRentScreen(),
    ),
  ),
  RouteName.tenantRequests => _page(
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            RequestsViewModel(c.read<TenantMaintenanceService>())..load(),
      ),
    ],
    child: const RequestsScreen(),
  ),
  RouteName.tenantNewRequest => _page(
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            NewRequestViewModel(c.read<TenantMaintenanceService>())..load(),
      ),
    ],
    child: const NewRequestScreen(),
  ),
  RouteName.tenantRequest => resourcePage(
    arguments,
    (id) => _page(
      providers: [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) =>
              RequestDetailViewModel(c.read<TenantMaintenanceService>(), id)
                ..load(),
        ),
      ],
      child: RequestDetailScreen(
        initialTab: arguments is ResourceArgs ? arguments.tab : 0,
      ),
    ),
  ),
  RouteName.tenantDocuments => _page(
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            TenantDocumentsViewModel(c.read<TenantLeasesService>())..load(),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            InstallmentsViewModel(c.read<TenantRentService>())..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => ReceiptsViewModel(c.read<TenantRentService>())..load(),
      ),
      ChangeNotifierProvider(create: _downloads),
    ],
    child: DocumentsScreen(initialTab: arguments is int ? arguments : 0),
  ),
  _ => null,
};
