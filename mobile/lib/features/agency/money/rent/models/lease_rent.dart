import 'installment.dart';
import 'lease_balance.dart';
import 'lease_info.dart';

class const PaymentFormData({
  required final LeaseInfo lease,
  required final LeaseBalance balance,
}) {}

class const LeaseRent({
  required final LeaseInfo lease,
  required final LeaseBalance balance,
  required final List<Installment> installments,
  required final bool truncated,
}) {}
