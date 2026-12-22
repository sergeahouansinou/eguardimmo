import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/app_clock.dart';
import '../services/agency_access_service.dart';
import '../tenants/services/tenants_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/scoped_agency_page.dart';
import 'models/open_case_target.dart';
import 'screens/aged_balance_screen.dart';
import 'screens/case_detail_screen.dart';
import 'screens/open_case_screen.dart';
import 'screens/recovery_home_screen.dart';
import 'services/recovery_service.dart';
import 'viewmodels/case_detail_viewmodel.dart';
import 'viewmodels/cases_viewmodel.dart';
import 'viewmodels/new_case_viewmodel.dart';
import 'viewmodels/recovery_viewmodels.dart';
import 'viewmodels/tenant_search_viewmodel.dart';

ChangeNotifierProvider<AgencyAccessViewModel> _access(String organization) =>
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    );

Widget _openCase({OpenCaseTarget? target}) => scopedAgencyPage(
  providers: (context, organization) => [
    ChangeNotifierProvider(
      key: ValueKey(target),
      create: (_) {
        final viewModel = NewCaseViewModel(
          context.read<RecoveryService>(),
          organization,
          initialLeaseId: target?.leaseId,
        );
        if (target != null) viewModel.preselect(target.partyId);
        return viewModel;
      },
    ),
    ChangeNotifierProvider(
      create: (_) =>
          TenantSearchViewModel(context.read<TenantsService>(), organization),
    ),
  ],
  child: const OpenCaseScreen(),
);

Widget? agencyRecoveryPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyRecoveryHome => scopedAgencyPage(
    providers: (context, organization) {
      final service = context.read<RecoveryService>();
      return [
        ChangeNotifierProvider(
          create: (_) => DebtBookViewModel(service, organization)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => CasesViewModel(
            service,
            organization,
            context.read<AppClock>().now,
          )..load(),
        ),
        _access(organization),
      ];
    },
    child: const RecoveryHomeScreen(),
  ),
  RouteName.agencyRecoveryCase => switch (arguments) {
    final ResourceArgs args when args.isValid => scopedAgencyPage(
      providers: (context, organization) => [
        ChangeNotifierProvider(
          key: ValueKey(args.id),
          create: (_) => CaseDetailViewModel(
            context.read<RecoveryService>(),
            organization,
            args.id,
            context.read<AppClock>().now,
          )..load(),
        ),
        _access(organization),
      ],
      child: const CaseDetailScreen(),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyRecoveryOpen => switch (arguments) {
    null => _openCase(),
    ItemArgs<OpenCaseTarget>(:final item) => _openCase(target: item),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyAgedBalance => scopedAgencyPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        create: (_) =>
            AgedBalanceViewModel(context.read<RecoveryService>(), organization)
              ..load(),
      ),
    ],
    child: const AgedBalanceScreen(),
  ),
  _ => null,
};
