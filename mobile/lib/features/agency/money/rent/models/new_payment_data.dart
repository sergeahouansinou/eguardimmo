import '../../../../../core/models/money.dart';
import 'installment.dart';
import 'lease_info.dart';

class const LeaseChoice({
  required final LeaseInfo lease,
  required final List<Installment> open,
}) {
  int get restMinor =>
      open.fold(0, (sum, item) => sum + (item.outstanding?.minor ?? 0));

  Money get rest => Money(restMinor, lease.currency);

  bool get hasRest => restMinor > 0;
}

class const NewPaymentData({
  required final List<LeaseChoice> choices,
  required final bool truncated,
}) {
  LeaseChoice? byId(String? id) {
    for (final choice in choices) {
      if (choice.lease.id == id) return choice;
    }
    return null;
  }
}
