import 'installment.dart';
import 'payment_query.dart';
import 'rent_payment.dart';

class const InstallmentPayments({
  required final Installment installment,
  required final String tenant,
  required final List<RentPayment> payments,
  required final bool truncated,
}) {
  int get percent {
    final total = installment.total.minor;
    final paid = installment.paidAmount?.minor ?? 0;
    if (total <= 0) return 0;
    return (paid * 100 ~/ total).clamp(0, 100);
  }

  List<RentPayment> filtered(PaymentFilters filters) => [
    for (final payment in payments)
      if (switch (filters.status) {
            PaymentStatusFilter.all => true,
            PaymentStatusFilter.recorded => !payment.isCancelled,
            PaymentStatusFilter.cancelled => payment.isCancelled,
          } &&
          (filters.method == null || payment.method == filters.method))
        payment,
  ]..sort((a, b) => b.receivedOn.compareTo(a.receivedOn));
}
