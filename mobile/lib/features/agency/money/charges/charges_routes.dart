import 'package:flutter/widgets.dart';

import 'expenses/expenses_pages.dart';
import 'regularization/regularization_pages.dart';

Widget? chargesPage(String? name, Object? arguments) =>
    expensesPage(name, arguments) ?? regularizationPage(name, arguments);

const Map<String, String> chargesParents = {
  ...expensesParents,
  ...regularizationParents,
};
