import 'package:flutter/widgets.dart';

import '../../../../core/routes/route_error_screen.dart';
import '../../../../core/routes/route_pages.dart';
import '../money_route_names.dart';
import '../widgets/money_org_page.dart';
import 'models/fee_statement.dart';
import 'models/payout_hold.dart';
import 'models/payout_request.dart';
import 'models/rows.dart';
import 'ownerfunds_pages.dart';
import 'ownerfunds_route_names.dart';

Widget _named<T extends Object>(
  Object? arguments,
  Widget Function(T item, String name) build,
) => switch (arguments) {
  NamedArgs<T>(:final item, :final name) => build(item, name),
  _ => const RouteErrorScreen(),
};

Widget? ownerFundsPage(String? name, Object? arguments) =>
    ownerFundsPageWith(name, arguments, moneyOrgPage);

Widget? ownerFundsPageWith(
  String? name,
  Object? arguments,
  OwnerFundsPageWrapper wrap,
) => switch (name) {
  MoneyRoutes.payouts => payoutsPage(wrap),
  OwnerFundsRoutes.batch => resourcePage(
    arguments,
    (id) => batchPage(wrap, id),
  ),
  OwnerFundsRoutes.mandant => resourcePage(
    arguments,
    (id) => mandantPage(wrap, id),
  ),
  MoneyRoutes.holds => holdsPage(wrap),
  OwnerFundsRoutes.hold => _named<PayoutHold>(
    arguments,
    (hold, name) => holdPage(wrap, hold, name),
  ),
  MoneyRoutes.fees => feesPage(wrap),
  OwnerFundsRoutes.fee => _named<FeeStatement>(
    arguments,
    (fee, name) => feePage(wrap, fee, name),
  ),
  OwnerFundsRoutes.simulation => simulationPage(wrap),
  MoneyRoutes.trust => trustPage(wrap),
  OwnerFundsRoutes.closing => closingPage(wrap),
  MoneyRoutes.payoutRequests => requestsPage(wrap),
  OwnerFundsRoutes.request => _named<PayoutAccountRequest>(
    arguments,
    (request, name) => requestPage(wrap, request, name),
  ),
  _ => null,
};

const Map<String, String> ownerFundsParents = {
  OwnerFundsRoutes.batch: MoneyRoutes.payouts,
  OwnerFundsRoutes.mandant: MoneyRoutes.payouts,
  OwnerFundsRoutes.hold: MoneyRoutes.holds,
  OwnerFundsRoutes.fee: MoneyRoutes.fees,
  OwnerFundsRoutes.simulation: MoneyRoutes.fees,
  OwnerFundsRoutes.closing: MoneyRoutes.trust,
  OwnerFundsRoutes.request: MoneyRoutes.payoutRequests,
};
