import '../money_route_names.dart';

/// Routes de détail des fonds de tiers, sous les entrées imposées du menu.
abstract final class OwnerFundsRoutes() {
  static const batch = '${MoneyRoutes.payouts}/lot';
  static const mandant = '${MoneyRoutes.payouts}/mandant';
  static const hold = '${MoneyRoutes.holds}/detail';
  static const fee = '${MoneyRoutes.fees}/detail';
  static const simulation = '${MoneyRoutes.fees}/simulation';
  static const closing = '${MoneyRoutes.trust}/cloture';
  static const request = '${MoneyRoutes.payoutRequests}/demande';
}
