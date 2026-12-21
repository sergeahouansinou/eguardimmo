import '../money_route_names.dart';

abstract final class RentRoutes() {
  static const installment = '${MoneyRoutes.installments}/detail';
  static const payment = '${MoneyRoutes.payments}/detail';
  static const newPayment = '${MoneyRoutes.payments}/nouveau';
  static const receipt = '${MoneyRoutes.receipts}/detail';
  static const lease = '${MoneyRoutes.rentOverview}/bail';
}
