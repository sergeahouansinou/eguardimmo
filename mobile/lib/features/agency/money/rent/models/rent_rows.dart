import 'installment.dart';
import 'lease_info.dart';
import 'rent_payment.dart';

class const InstallmentRow({
  required final Installment installment,
  required final String tenant,
  final String? unit,
}) {
  factory InstallmentRow.of(Installment installment, LeaseDirectory names) =>
      InstallmentRow(
        installment: installment,
        tenant: names.tenantOf(installment.leaseId),
        unit: names.unitOf(installment.leaseId),
      );
}

class const PaymentRow({
  required final RentPayment payment,
  required final String tenant,
  required final String? leaseReference,
  final String? unit,
}) {
  factory PaymentRow.of(RentPayment payment, LeaseDirectory names) =>
      PaymentRow(
        payment: payment,
        tenant: names.tenantOf(payment.leaseId),
        leaseReference: names.of(payment.leaseId)?.reference,
        unit: names.unitOf(payment.leaseId),
      );
}
