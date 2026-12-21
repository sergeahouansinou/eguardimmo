import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/lease_rent.dart';
import '../models/payment_commands.dart';
import '../models/rent_batches.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';

class LeaseRentViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization,
  final String leaseId, {
  super.logger,
}) extends AsyncViewModel<LeaseRent> with IdempotentWrites<LeaseRent> {
  static const shownInstallments = 12;

  GenerationReport? _generation;
  RefundResult? _refund;

  GenerationReport? get generation => _generation;
  RefundResult? get refund => _refund;

  @override
  Future<LeaseRent> fetch() async {
    final lease = await _read.lease(organization, leaseId);
    final balance = await _read.leaseBalance(organization, leaseId);
    final installments = await _read.installments(organization, lease: leaseId);
    final recent = [...installments.items]
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    return LeaseRent(
      lease: lease,
      balance: balance,
      installments: recent.take(shownInstallments).toList(),
      truncated: installments.truncated,
    );
  }

  Future<WriteResult> generate() async {
    _generation = null;
    final result = await write('generate', (key) async {
      _generation = await _writes.generateInstallments(
        organization,
        leaseId,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }

  Future<WriteResult> refundAdvance(RefundCommand command) async {
    _refund = null;
    final result = await write(command.fingerprint, (key) async {
      _refund = await _writes.refundAdvance(
        organization,
        command,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}
