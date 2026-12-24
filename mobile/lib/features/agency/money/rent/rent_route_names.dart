import '../money_route_names.dart';

abstract final class RentRoutes() {
  static const installment = '${MoneyRoutes.installments}/detail';
  static const payment = '${MoneyRoutes.payments}/detail';
  static const newInstallment = '${MoneyRoutes.installments}/nouveau';
  static const installmentPayments = '${MoneyRoutes.installments}/paiements';
  static const newPayment = '${MoneyRoutes.payments}/nouveau';
  static const lease = '${MoneyRoutes.rentOverview}/bail';
}
