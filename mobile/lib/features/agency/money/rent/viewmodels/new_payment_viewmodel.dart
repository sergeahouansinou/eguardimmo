import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/installment.dart';
import '../models/new_payment_data.dart';
import '../models/payment_commands.dart';
import '../models/rent_payment.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';

class NewPaymentViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<NewPaymentData>
    with IdempotentWrites<NewPaymentData> {
  RentPayment? _recorded;

  RentPayment? get recorded => _recorded;

  @override
  Future<NewPaymentData> fetch() async {
    final leases = await _read.leases(organization);
    final installments = await _read.installments(organization);
    final open = <String, List<Installment>>{};
    for (final item in installments.items) {
      if (item.status.isOpen) (open[item.leaseId] ??= []).add(item);
    }
    final choices = [
      for (final lease in leases.items)
        if (lease.phase != 'draft')
          if (lease.phase != 'ended' || open.containsKey(lease.id))
            LeaseChoice(lease: lease, open: open[lease.id] ?? const []),
    ]..sort((a, b) => b.restMinor.compareTo(a.restMinor));
    return NewPaymentData(
      choices: choices,
      truncated: leases.truncated || installments.truncated,
    );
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
