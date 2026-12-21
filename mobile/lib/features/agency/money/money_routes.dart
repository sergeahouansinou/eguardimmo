import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/services/api_client.dart';
import 'accounting/accounting_routes.dart';
import 'banking/banking_routes.dart';
import 'charges/charges_routes.dart';
import 'invoicing/invoicing_routes.dart';
import 'ownerfunds/ownerfunds_routes.dart';
import 'rent/rent_routes.dart';
import 'screens/money_hub_screen.dart';
import 'services/money_access_service.dart';
import 'viewmodels/money_access_viewmodel.dart';
import 'widgets/money_org_page.dart';

/// Pages de l'espace Argent : le hub puis, un sous-domaine par ligne, les
/// pages de chaque domaine. Chaque domaine fournit `xxxPage(name, arguments)`
/// et `xxxParents` (écran → écran parent pour la pile de navigation).
Widget? moneyPage(String? name, Object? arguments) =>
    _hub(name) ??
    rentPage(name, arguments) ??
    invoicingPage(name, arguments) ??
    chargesPage(name, arguments) ??
    bankingPage(name, arguments) ??
    ownerFundsPage(name, arguments) ??
    accountingPage(name, arguments);

Widget? _hub(String? name) => switch (name) {
  RouteName.agencyMoneyHome => moneyOrgPage(
    providers: (context, organization) => [
      ChangeNotifierProvider(
        create: (c) => MoneyAccessViewModel(
          MoneyAccessService(c.read<ApiClient>()),
          organization,
        )..load(),
      ),
    ],
    child: const MoneyHubScreen(),
  ),
  _ => null,
};

const Map<String, String> moneyParents = {
  RouteName.agencyMoneyHome: RouteName.agencyHome,
  ...rentParents,
  ...invoicingParents,
  ...chargesParents,
  ...bankingParents,
  ...ownerFundsParents,
  ...accountingParents,
};
