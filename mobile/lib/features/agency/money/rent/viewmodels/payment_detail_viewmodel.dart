import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/installment.dart';
import '../models/payment_detail.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';

class PaymentDetailViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization,
  final String paymentId, {
  super.logger,
}) extends AsyncViewModel<PaymentDetail> with IdempotentWrites<PaymentDetail> {
  @override
  Future<PaymentDetail> fetch() async {
    final payment = await _read.payment(organization, paymentId);
    final lease = await _read.lease(organization, payment.leaseId);
    final ids = {for (final a in payment.allocations) a.installmentId};
    final installments = await Future.wait([
      for (final id in ids) _read.installment(organization, id),
    ]);
    return PaymentDetail(
      payment: payment,
      lease: lease,
      installments: <String, Installment>{
        for (final installment in installments) installment.id: installment,
      },
    );
  }

  Future<WriteResult> cancel(String reason) async {
    final result = await write('cancel|$reason', (key) async {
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
