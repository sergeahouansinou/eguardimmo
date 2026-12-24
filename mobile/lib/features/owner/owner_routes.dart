import 'package:flutter/widgets.dart';

import 'owner_finance_routes.dart';
import 'owner_home_routes.dart';
import 'owner_papers_routes.dart';

Widget? ownerPage(String? name, Object? arguments) =>
    ownerHomePage(name, arguments) ??
    ownerFinancePage(name, arguments) ??
    ownerPapersPage(name, arguments);
