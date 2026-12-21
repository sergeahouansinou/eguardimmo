import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../core/display/list_display_controller.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/routes/route_error_screen.dart';
import '../../../../core/routes/route_pages.dart';
import '../../../../core/services/api_client.dart';
import '../../services/agency_service.dart';
import '../money_route_names.dart';
import '../services/money_access_service.dart';
import '../viewmodels/money_access_viewmodel.dart';
import '../widgets/money_org_page.dart';
import 'banking_route_names.dart';
import 'display/banking_display_specs.dart';
import 'models/bank_line.dart';
import 'models/bank_reconciliation.dart';
import 'models/bank_rule.dart';
import 'models/bank_statement.dart';
import 'online/banking_online_routes.dart';
import 'screens/account_form_screen.dart';
import 'screens/bank_account_screen.dart';
import 'screens/bank_accounts_screen.dart';
import 'screens/bank_line_screen.dart';
import 'screens/bank_lines_screen.dart';
import 'screens/book_lines_screen.dart';
import 'screens/reconciliation_build_screen.dart';
import 'screens/reconciliation_screen.dart';
import 'screens/reconciliations_screen.dart';
import 'screens/rule_form_screen.dart';
import 'screens/rules_screen.dart';
import 'screens/statement_import_screen.dart';
import 'screens/statement_screen.dart';
import 'screens/statements_screen.dart';
import 'services/banking_service.dart';
import 'services/reconciliation_service.dart';
import 'viewmodels/accounts_viewmodels.dart';
import 'viewmodels/book_lines_viewmodel.dart';
import 'viewmodels/lines_viewmodels.dart';
import 'viewmodels/reconciliations_viewmodels.dart';
import 'viewmodels/rules_viewmodels.dart';
import 'viewmodels/statements_viewmodels.dart';

Widget _page({
  required List<SingleChildWidget> Function(BuildContext context, String org)
  providers,
  required Widget child,
}) => moneyOrgPage(
  providers: (context, organization) => [
    ChangeNotifierProvider(
      create: (c) => MoneyAccessViewModel(
        MoneyAccessService(c.read<ApiClient>()),
        organization,
      )..load(),
    ),
    Provider(create: (c) => BankingService(c.read<ApiClient>())),
    Provider(create: (c) => ReconciliationService(c.read<ApiClient>())),
    ...providers(context, organization),
  ],
  child: child,
);

String? _optionalId(Object? arguments) => switch (arguments) {
  final ResourceArgs args when args.isValid => args.id,
  _ => null,
};

Widget? bankingPage(String? name, Object? arguments) =>
    bankingOnlinePage(name, arguments) ??
    switch (name) {
      MoneyRoutes.bankAccounts => _page(
        providers: (context, org) => [
          ChangeNotifierProvider(
            create: (c) =>
                BankAccountsViewModel(c.read<BankingService>(), org)..load(),
          ),
        ],
        child: const BankAccountsScreen(),
      ),
      BankingRoutes.account => resourcePage(
        arguments,
        (id) => _page(
          providers: (context, org) => [
            ChangeNotifierProvider(
              key: ValueKey(id),
              create: (c) =>
                  BankAccountDetailViewModel(c.read<BankingService>(), org, id)
                    ..load(),
            ),
          ],
          child: const BankAccountScreen(),
        ),
      ),
      BankingRoutes.accountForm => switch (arguments) {
        AccountFormArgs(:final mode, :final account) => _page(
          providers: (context, org) => [
            ChangeNotifierProvider(
              create: (c) => AccountFormViewModel(
                c.read<BankingService>(),
                org,
                mode,
                account: account,
              )..load(),
            ),
          ],
          child: AccountFormScreen(account: account),
        ),
        _ => const RouteErrorScreen(),
      },
      BankingRoutes.statements => _page(
        providers: (context, org) => [
          ChangeNotifierProvider(
            create: (c) => StatementsViewModel(
              c.read<BankingService>(),
              org,
              accountId: _optionalId(arguments),
            )..load(),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                ListDisplayController<BankStatement>(statementsDisplay)..load(),
          ),
        ],
        child: const StatementsScreen(),
      ),
      BankingRoutes.statement => resourcePage(
        arguments,
        (id) => _page(
          providers: (context, org) => [
            ChangeNotifierProvider(
              key: ValueKey(id),
              create: (c) =>
                  StatementViewModel(c.read<BankingService>(), org, id)..load(),
            ),
          ],
          child: const StatementScreen(),
        ),
      ),
      BankingRoutes.statementImport => resourcePage(
        arguments,
        (id) => _page(
          providers: (context, org) => [
            ChangeNotifierProvider(
              key: ValueKey(id),
              create: (c) =>
                  StatementImportViewModel(c.read<BankingService>(), org, id)
                    ..load(),
            ),
          ],
          child: const StatementImportScreen(),
        ),
      ),
      MoneyRoutes.bankLines => _page(
        providers: (context, org) => [
          ChangeNotifierProvider(
            create: (c) => BankLinesViewModel(
              c.read<BankingService>(),
              c.read<ReconciliationService>(),
              org,
              statementId: _optionalId(arguments),
            )..load(),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                ListDisplayController<BankLine>(linesDisplay)..load(),
          ),
        ],
        child: const BankLinesScreen(),
      ),
      BankingRoutes.line => resourcePage(
        arguments,
        (id) => _page(
          providers: (context, org) => [
            ChangeNotifierProvider(
              key: ValueKey(id),
              create: (c) => BankLineViewModel(
                c.read<BankingService>(),
                c.read<ReconciliationService>(),
                org,
                id,
              )..load(),
            ),
          ],
          child: const BankLineScreen(),
        ),
      ),
      BankingRoutes.bookLines => switch (arguments) {
        ItemArgs<BankLine>(:final item) => _page(
          providers: (context, org) => [
            ChangeNotifierProvider(
              create: (c) =>
                  BookLinesViewModel(c.read<ReconciliationService>(), org, item)
                    ..load(),
            ),
          ],
          child: BookLinesScreen(line: item),
        ),
        _ => const RouteErrorScreen(),
      },
      BankingRoutes.rules => _page(
        providers: (context, org) => [
          ChangeNotifierProvider(
            create: (c) => RulesViewModel(
              c.read<BankingService>(),
              c.read<ReconciliationService>(),
              org,
            )..load(),
          ),
          ChangeNotifierProvider(
            create: (_) =>
                ListDisplayController<BankRule>(rulesDisplay)..load(),
          ),
        ],
        child: const RulesScreen(),
      ),
      BankingRoutes.rule => _page(
        providers: (context, org) => [
          ChangeNotifierProvider(
            create: (c) => RuleFormViewModel(
              c.read<BankingService>(),
              c.read<ReconciliationService>(),
              c.read<AgencyService>(),
              org,
              rule: switch (arguments) {
                ItemArgs<BankRule>(:final item) => item,
                _ => null,
              },
            )..load(),
          ),
        ],
        child: RuleFormScreen(
          rule: switch (arguments) {
            ItemArgs<BankRule>(:final item) => item,
            _ => null,
          },
        ),
      ),
      MoneyRoutes.reconciliations => _page(
        providers: (context, org) => [
          ChangeNotifierProvider(
            create: (c) =>
                ReconciliationsViewModel(c.read<ReconciliationService>(), org)
                  ..load(),
          ),
          ChangeNotifierProvider(
            create: (_) => ListDisplayController<BankReconciliation>(
              reconciliationsDisplay,
            )..load(),
          ),
        ],
        child: const ReconciliationsScreen(),
      ),
      BankingRoutes.reconciliation => resourcePage(
        arguments,
        (id) => _page(
          providers: (context, org) => [
            ChangeNotifierProvider(
              key: ValueKey(id),
              create: (c) => ReconciliationViewModel(
                c.read<ReconciliationService>(),
                org,
                id,
              )..load(),
            ),
          ],
          child: const ReconciliationScreen(),
        ),
      ),
      BankingRoutes.reconciliationBuild => _page(
        providers: (context, org) => [
          ChangeNotifierProvider(
            create: (c) => ReconciliationBuildViewModel(
              c.read<BankingService>(),
              c.read<ReconciliationService>(),
              org,
            )..load(),
          ),
        ],
        child: const ReconciliationBuildScreen(),
      ),
      _ => null,
    };

const Map<String, String> bankingParents = {
  MoneyRoutes.bankAccounts: RouteName.agencyMoneyHome,
  MoneyRoutes.bankLines: RouteName.agencyMoneyHome,
  MoneyRoutes.reconciliations: RouteName.agencyMoneyHome,
  BankingRoutes.account: MoneyRoutes.bankAccounts,
  BankingRoutes.accountForm: MoneyRoutes.bankAccounts,
  BankingRoutes.statements: MoneyRoutes.bankAccounts,
  BankingRoutes.statement: BankingRoutes.statements,
  BankingRoutes.statementImport: MoneyRoutes.bankAccounts,
  BankingRoutes.line: MoneyRoutes.bankLines,
  BankingRoutes.bookLines: MoneyRoutes.bankLines,
  BankingRoutes.rules: MoneyRoutes.bankLines,
  BankingRoutes.rule: BankingRoutes.rules,
  BankingRoutes.reconciliation: MoneyRoutes.reconciliations,
  BankingRoutes.reconciliationBuild: MoneyRoutes.reconciliations,
  ...onlineParents,
};
