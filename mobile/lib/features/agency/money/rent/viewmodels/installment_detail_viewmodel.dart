import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/installment_detail.dart';
import '../models/payment_commands.dart';
import '../models/rent_payment.dart';
import '../models/rent_receipt.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';

class InstallmentDetailViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization,
  final String installmentId, {
  super.logger,
}) extends AsyncViewModel<InstallmentDetail>
    with IdempotentWrites<InstallmentDetail> {
  RentReceipt? _issuedReceipt;
  RentPayment? _recorded;

  RentReceipt? get issuedReceipt => _issuedReceipt;
  RentPayment? get recorded => _recorded;

  RentReadService get reader => _read;

  @override
  Future<InstallmentDetail> fetch() async {
    final installment = await _read.installment(organization, installmentId);
    final lease = await _read.lease(organization, installment.leaseId);
    final balance = await _read.leaseBalance(organization, installment.leaseId);
    final payments = await _read.payments(
      organization,
      lease: installment.leaseId,
    );
    return InstallmentDetail(
      installment: installment,
      lease: lease,
      balance: balance,
      payments: [
        for (final payment in payments.items)
          if (payment.allocations.any((a) => a.installmentId == installmentId))
            payment,
      ],
      paymentsTruncated: payments.truncated,
    );
  }

  Future<WriteResult> issueNotice() => _then(
    'issue',
    (key) =>
        _writes.issueNotice(organization, installmentId, idempotencyKey: key),
  );

  Future<WriteResult> cancel(String reason) => _then(
    'cancel|$reason',
    (key) => _writes.cancelInstallment(
      organization,
      installmentId,
      reason,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> issueReceipt() async {
    final result = await write('receipt', (key) async {
      _issuedReceipt = await _writes.issueReceipt(
        organization,
        installmentId,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> recordPayment(NewPayment payment) async {
    _recorded = null;
    final result = await write(payment.fingerprint, (key) async {
      _recorded = await _writes.recordPayment(
        organization,
        payment,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> cancelPayment(String paymentId, String reason) => _then(
    'cancel-payment|$paymentId|$reason',
    (key) => _writes.cancelPayment(
      organization,
      paymentId,
      reason,
      idempotencyKey: key,
    ),
  );

  Future<WriteResult> _then(
    String fingerprint,
    Future<Object?> Function(String key) send,
  ) async {
    final result = await write(fingerprint, (key) async {
      await send(key);
    });
    if (result is WriteDone) await load();
    return result;
  }
}
