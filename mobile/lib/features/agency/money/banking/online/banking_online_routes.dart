import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../../core/display/list_display_controller.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/routes/route_args.dart';
import '../../../../../core/routes/route_error_screen.dart';
import '../../../../../core/services/api_client.dart';
import '../../money_route_names.dart';
import '../../services/money_access_service.dart';
import '../../viewmodels/money_access_viewmodel.dart';
import '../../widgets/money_org_page.dart';
import '../banking_route_names.dart';
import '../display/banking_display_specs.dart';
import 'models/online_payment.dart';
import 'screens/online_payment_screen.dart';
import 'screens/online_payments_screen.dart';
import 'screens/payment_account_screen.dart';
import 'services/online_payments_service.dart';
import 'viewmodels/online_viewmodels.dart';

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
    Provider(create: (c) => OnlinePaymentsService(c.read<ApiClient>())),
    ...providers(context, organization),
  ],
  child: child,
);

Widget? bankingOnlinePage(String? name, Object? arguments) => switch (name) {
  MoneyRoutes.onlinePayments => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) =>
            OnlinePaymentsViewModel(c.read<OnlinePaymentsService>(), org)
              ..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            ListDisplayController<OnlinePayment>(onlinePaymentsDisplay)..load(),
      ),
    ],
    child: const OnlinePaymentsScreen(),
  ),
  BankingRoutes.onlinePayment => switch (arguments) {
    ItemArgs<OnlinePayment>(:final item) => _page(
      providers: (context, org) => const [],
      child: OnlinePaymentScreen(payment: item),
    ),
    _ => const RouteErrorScreen(),
  },
  MoneyRoutes.paymentAccount => _page(
    providers: (context, org) => [
      ChangeNotifierProvider(
        create: (c) =>
            PaymentAccountViewModel(c.read<OnlinePaymentsService>(), org)
              ..load(),
      ),
    ],
    child: const PaymentAccountScreen(),
  ),
  _ => null,
};

const Map<String, String> onlineParents = {
  MoneyRoutes.onlinePayments: RouteName.agencyMoneyHome,
  MoneyRoutes.paymentAccount: RouteName.agencyMoneyHome,
  BankingRoutes.onlinePayment: MoneyRoutes.onlinePayments,
};
