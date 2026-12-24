import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_pages.dart';
import '../../../../../core/services/api_client.dart';
import '../../money_route_names.dart';
import '../charges_route_names.dart';
import '../common/viewmodels/charges_choices_viewmodel.dart';
import '../common/widgets/charges_org_page.dart';
import 'screens/expense_form_screen.dart';
import 'screens/expense_screen.dart';
import 'screens/expenses_screen.dart';
import 'services/expenses_service.dart';
import 'viewmodels/expense_register_viewmodel.dart';
import 'viewmodels/expense_viewmodel.dart';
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
  MoneyRoutes.expenses || ChargesRoutes.expenseRegister => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) =>
            ExpenseRegisterViewModel(c.read<ExpensesService>(), org)..load(),
      ),
    ],
    child: const ExpensesScreen(),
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
  ChargesRoutes.expenseRegister: RouteName.agencyMoneyHome,
  ChargesRoutes.expense: MoneyRoutes.expenses,
  ChargesRoutes.expenseNew: MoneyRoutes.expenses,
};
