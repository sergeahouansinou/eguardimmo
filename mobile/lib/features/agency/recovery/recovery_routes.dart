import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../services/agency_access_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../widgets/scoped_agency_page.dart';
import 'display/recovery_display_specs.dart';
import 'models/debt_row.dart';
import 'models/open_case_target.dart';
import 'models/recovery_case.dart';
import 'screens/aged_balance_screen.dart';
import 'screens/case_detail_screen.dart';
import 'screens/open_case_screen.dart';
import 'screens/recovery_home_screen.dart';
import 'services/recovery_service.dart';
import 'viewmodels/recovery_viewmodels.dart';

ChangeNotifierProvider<AgencyAccessViewModel> _access(String organization) =>
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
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
          create: (_) => CasesViewModel(service, organization)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => ListDisplayController<DebtRow>(debtsDisplay)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<RecoveryCase>(casesDisplay)..load(),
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
          )..load(),
        ),
        _access(organization),
      ],
      child: CaseDetailScreen(initialTab: args.tab),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyRecoveryOpen => switch (arguments) {
    ItemArgs<OpenCaseTarget>(:final item) => scopedAgencyPage(
      providers: (context, organization) => [
        ChangeNotifierProvider(
          key: ValueKey(item),
          create: (_) => OpenCaseViewModel(
            context.read<RecoveryService>(),
            organization,
            item.partyId,
            item.leaseId,
          )..load(),
        ),
      ],
      child: const OpenCaseScreen(),
    ),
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
