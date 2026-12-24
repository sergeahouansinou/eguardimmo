import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/installment_payments.dart';
import '../models/payment_query.dart';
import '../models/rent_payment.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';
import 'directory_loading.dart';

class InstallmentPaymentsViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization,
  final String installmentId, {
  super.logger,
}) extends AsyncViewModel<InstallmentPayments>
    with IdempotentWrites<InstallmentPayments> {
  PaymentFilters _filters = PaymentFilters.defaults;

  PaymentFilters get filters => _filters;

  void applyFilters(PaymentFilters filters) {
    _filters = filters;
    notifySafely();
  }

  List<RentPayment> get visible {
    final data = state.dataOrNull;
    return data == null ? const [] : data.filtered(_filters);
  }

  @override
  Future<InstallmentPayments> fetch() async {
    final installment = await _read.installment(organization, installmentId);
    final directory = await readDirectory(_read, organization);
    final payments = await _read.payments(
      organization,
      lease: installment.leaseId,
    );
    return InstallmentPayments(
      installment: installment,
      tenant: directory.directory.tenantOf(installment.leaseId),
      payments: [
        for (final payment in payments.items)
          if (payment.allocations.any((a) => a.installmentId == installmentId))
            payment,
      ],
      truncated: payments.truncated,
    );
  }

  Future<WriteResult> cancel(String paymentId, String reason) async {
    final result = await write('cancel|$paymentId|$reason', (key) async {
      await _writes.cancelPayment(
        organization,
        paymentId,
        reason,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}
