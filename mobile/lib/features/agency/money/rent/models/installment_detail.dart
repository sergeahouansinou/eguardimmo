import 'installment.dart';
import 'lease_balance.dart';
import 'lease_info.dart';
import 'rent_payment.dart';

class const InstallmentDetail({
  required final Installment installment,
  required final LeaseInfo? lease,
  required final LeaseBalance balance,
  required final List<RentPayment> payments,
  required final bool paymentsTruncated,
}) {}
