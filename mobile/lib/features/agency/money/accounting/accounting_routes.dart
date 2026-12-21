import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_error_screen.dart';
import '../../../../core/routes/route_pages.dart';
import '../../../../core/services/api_client.dart';
import '../../../../core/services/app_clock.dart';
import '../money_route_names.dart';
import '../services/money_access_service.dart';
import '../viewmodels/money_access_viewmodel.dart';
import '../widgets/money_org_page.dart';
import 'accounting_route_names.dart';
import 'display/accounting_display_specs.dart';
import 'models/journal_entry.dart';
import 'models/journal_line.dart';
import 'screens/entries_screen.dart';
import 'screens/entry_detail_screen.dart';
import 'screens/lease_statement_screen.dart';
import 'screens/ledger_screen.dart';
import 'screens/lines_host.dart';
import 'screens/periods_screen.dart';
import 'screens/trial_balance_screen.dart';
import 'services/accounting_export_service.dart';
import 'services/accounting_service.dart';
import 'services/lease_accounting_service.dart';
import 'services/ledger_matching_service.dart';
import 'services/lines_export_service.dart';
import 'viewmodels/currencies_viewmodel.dart';
import 'viewmodels/entries_viewmodel.dart';
import 'viewmodels/entry_viewmodel.dart';
import 'viewmodels/lease_statement_viewmodel.dart';
import 'viewmodels/ledger_viewmodel.dart';
import 'viewmodels/periods_viewmodel.dart';
import 'viewmodels/trial_balance_viewmodel.dart';

List<SingleChildWidget> _services(String organization) => [
  Provider<AccountingService>(
    create: (c) => AccountingService(c.read<ApiClient>()),
  ),
  Provider<LeaseAccountingService>(
    create: (c) => LeaseAccountingService(c.read<ApiClient>()),
  ),
  Provider<LedgerMatchingService>(
    create: (c) => LedgerMatchingService(c.read<ApiClient>()),
  ),
  Provider<AccountingExportService>(
    create: (c) => AccountingExportService(c.read<ApiClient>()),
  ),
  Provider<LinesExportService>(
    create: (c) => LinesExportService(c.read<AccountingService>()),
  ),
];

typedef MoneyPageWrapper = Widget Function({
  required List<SingleChildWidget> Function(
    BuildContext context,
    String organization,
  )
  providers,
  required Widget child,
});

Widget? accountingPage(String? name, Object? arguments) =>
    accountingPageWith(name, arguments, moneyOrgPage);

Widget? accountingPageWith(
  String? name,
  Object? arguments,
  MoneyPageWrapper wrap,
) {
  Widget page({
    required List<SingleChildWidget> Function(String organization) providers,
    required Widget child,
  }) => wrap(
    providers: (context, organization) => [
      ..._services(organization),
      ...providers(organization),
    ],
    child: child,
  );
  return switch (name) {
    MoneyRoutes.ledger => switch (arguments) {
      null || LedgerArgs(isValid: true) => page(
        providers: (organization) {
          final args = arguments is LedgerArgs ? arguments : null;
          return [
            ChangeNotifierProvider(
              create: (c) => LedgerViewModel(
                c.read<AccountingService>(),
                organization,
                clock: c.read<AppClock>().now,
                account: args?.account,
                currency: args?.currency,
              )..load(),
            ),
          ];
        },
        child: const LedgerScreen(),
      ),
      _ => const RouteErrorScreen(),
    },
    MoneyRoutes.trialBalance => page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) => TrialBalanceViewModel(
            c.read<AccountingService>(),
            organization,
            clock: c.read<AppClock>().now,
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<BalanceRow>(balanceDisplay)..load(),
        ),
      ],
      child: const TrialBalanceScreen(),
    ),
    MoneyRoutes.entries => page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) =>
              EntriesViewModel(c.read<AccountingService>(), organization)
                ..load(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ListDisplayController<JournalEntry>(entriesDisplay)..load(),
        ),
      ],
      child: const EntriesScreen(),
    ),
    MoneyRoutes.periods => page(
      providers: (organization) => [
        ChangeNotifierProvider(
          create: (c) =>
              PeriodsViewModel(c.read<AccountingService>(), organization)
                ..load(),
        ),
      ],
      child: const PeriodsScreen(),
    ),
    AccountingRoutes.entry => resourcePage(
      arguments,
      (id) => page(
        providers: (organization) => [
          ChangeNotifierProvider(
            key: ValueKey(id),
            create: (c) =>
                EntryViewModel(c.read<AccountingService>(), organization, id)
                  ..load(),
          ),
        ],
        child: const EntryDetailScreen(),
      ),
    ),
    AccountingRoutes.lines => switch (arguments) {
      null || LinesArgs(isValid: true) => page(
        providers: (organization) => [
          ChangeNotifierProvider(
            create: (c) {
              final viewModel = CurrenciesViewModel(
                c.read<AccountingService>(),
                organization,
              );
              if (!(arguments is LinesArgs && arguments.currency != null)) {
                viewModel.load();
              }
              return viewModel;
            },
          ),
          ChangeNotifierProvider(
            create: (c) => MoneyAccessViewModel(
              MoneyAccessService(c.read<ApiClient>()),
              organization,
            )..load(),
          ),
        ],
        child: LinesHost(
          args: arguments is LinesArgs ? arguments : const LinesArgs(),
        ),
      ),
      _ => const RouteErrorScreen(),
    },
    AccountingRoutes.leaseStatement => switch (arguments) {
      final LeaseStatementArgs args when args.isValid => page(
        providers: (organization) => [
          ChangeNotifierProvider(
            key: ValueKey('${args.lease}|${args.currency}'),
            create: (c) => LeaseStatementViewModel(
              c.read<LeaseAccountingService>(),
              organization,
              args.lease,
              args.currency,
              clock: c.read<AppClock>().now,
            )..load(),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                ListDisplayController<JournalLine>(leaseLinesDisplay)..load(),
          ),
        ],
        child: LeaseStatementScreen(label: args.label),
      ),
      _ => const RouteErrorScreen(),
    },
    _ => null,
  };
}

const Map<String, String> accountingParents = {
  MoneyRoutes.ledger: RouteName.agencyMoneyHome,
  MoneyRoutes.entries: RouteName.agencyMoneyHome,
  MoneyRoutes.trialBalance: RouteName.agencyMoneyHome,
  MoneyRoutes.periods: RouteName.agencyMoneyHome,
  AccountingRoutes.entry: MoneyRoutes.entries,
  AccountingRoutes.lines: MoneyRoutes.entries,
  AccountingRoutes.leaseStatement: MoneyRoutes.ledger,
};
