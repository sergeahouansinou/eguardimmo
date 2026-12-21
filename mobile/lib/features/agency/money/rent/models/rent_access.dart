import '../../models/money_access.dart';

class const RentAccess(final MoneyAccess? access) {
  bool get canRecord =>
      access == null ||
      (access!.level(MoneyDomain.rentCollection) != MoneyLevel.none &&
          access!.level(MoneyDomain.rentCollection) != MoneyLevel.read);

  bool get canOperate =>
      access == null || access!.canWrite(MoneyDomain.rentOperations);

  bool get canRefund =>
      access == null || access!.canWrite(MoneyDomain.rentRefunds);
}
