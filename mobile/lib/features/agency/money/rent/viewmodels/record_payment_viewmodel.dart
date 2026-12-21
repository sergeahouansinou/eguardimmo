import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/lease_rent.dart';
import '../models/payment_commands.dart';
import '../models/rent_payment.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';

class RecordPaymentViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization, {
  String? leaseId,
  super.logger,
}) extends AsyncViewModel<PaymentFormData?>
    with IdempotentWrites<PaymentFormData?> {
  String? _leaseId = leaseId;
  RentPayment? _recorded;

  String? get leaseId => _leaseId;
  RentPayment? get recorded => _recorded;

  Future<void> chooseLease(String id) {
    _leaseId = id;
    return load(keepPrevious: false);
  }

  @override
  Future<PaymentFormData?> fetch() async {
    final id = _leaseId;
    if (id == null) return null;
    final lease = await _read.lease(organization, id);
    final balance = await _read.leaseBalance(organization, id);
    return PaymentFormData(lease: lease, balance: balance);
  }

  Future<WriteResult> submit(NewPayment payment) async {
    _recorded = null;
    return write(payment.fingerprint, (key) async {
      _recorded = await _writes.recordPayment(
        organization,
        payment,
        idempotencyKey: key,
      );
    });
  }
}
