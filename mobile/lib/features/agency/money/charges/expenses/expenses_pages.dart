import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_pages.dart';
import '../../../../../core/services/api_client.dart';
import '../../money_route_names.dart';
import '../charges_route_names.dart';
import '../common/viewmodels/charges_choices_viewmodel.dart';
import '../common/widgets/charges_org_page.dart';
import 'display/expenses_display_specs.dart';
import 'models/expense.dart';
import 'models/expense_overview.dart';
import 'screens/expense_form_screen.dart';
import 'screens/expense_register_screen.dart';
import 'screens/expense_screen.dart';
import 'screens/expenses_screen.dart';
import 'services/expenses_service.dart';
import 'viewmodels/expense_register_viewmodel.dart';
import 'viewmodels/expense_viewmodel.dart';
import 'viewmodels/expenses_overview_viewmodel.dart';
import 'viewmodels/new_expense_viewmodel.dart';

Widget _page({
  required List<SingleChildWidget> Function(BuildContext context, String org)
  providers,
  required Widget child,
}) => chargesOrgPage(
  providers: (context, organization) => [
    Provider(create: (c) => ExpensesService(c.read<ApiClient>())),
    ...providers(context, organization),
  ],
  child: child,
);

Widget? expensesPage(String? name, Object? arguments) => switch (name) {
  MoneyRoutes.expenses => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) =>
            ExpensesOverviewViewModel(c.read<ExpensesService>(), org)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<ExpenseRow>(expenseRowsDisplay)..load(),
      ),
    ],
    child: const ExpensesScreen(),
  ),
  ChargesRoutes.expenseRegister => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) =>
            ExpenseRegisterViewModel(c.read<ExpensesService>(), org)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<Expense>(expenseRegisterDisplay)..load(),
      ),
    ],
    child: const ExpenseRegisterScreen(),
  ),
  ChargesRoutes.expense => resourcePage(
    arguments,
    (id) => _page(
      providers: (context, org) => [
        ChangeNotifierProvider(
          key: ValueKey(id),
          create: (c) => ExpenseViewModel(
            c.read<ExpensesService>(),
            c.read<ChargesChoicesViewModel>().unitsOf,
            org,
            id,
          )..load(),
        ),
      ],
      child: const ExpenseScreen(),
    ),
  ),
  ChargesRoutes.expenseNew => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) => NewExpenseViewModel(c.read<ExpensesService>(), org),
      ),
    ],
    child: const ExpenseFormScreen(),
  ),
  _ => null,
};

const Map<String, String> expensesParents = {
  MoneyRoutes.expenses: RouteName.agencyMoneyHome,
  ChargesRoutes.expenseRegister: MoneyRoutes.expenses,
  ChargesRoutes.expense: ChargesRoutes.expenseRegister,
  ChargesRoutes.expenseNew: MoneyRoutes.expenses,
};
