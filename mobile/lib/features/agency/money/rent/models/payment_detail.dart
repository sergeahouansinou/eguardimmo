import 'installment.dart';
import 'lease_info.dart';
import 'rent_payment.dart';

class const PaymentDetail({
  required final RentPayment payment,
  required final LeaseInfo? lease,
  required final Map<String, Installment> installments,
}) {}
