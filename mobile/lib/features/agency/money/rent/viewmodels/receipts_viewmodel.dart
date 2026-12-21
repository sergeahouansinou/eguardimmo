import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/state/idempotent_writes.dart';
import '../models/rent_batches.dart';
import '../models/rent_list.dart';
import '../models/rent_receipt.dart';
import '../services/rent_read_service.dart';
import '../services/rent_write_service.dart';

class ReceiptsViewModel(
  final RentReadService _read,
  final RentWriteService _writes,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<RentList<RentReceipt>>
    with IdempotentWrites<RentList<RentReceipt>> {
  BatchReport? _report;

  BatchReport? get report => _report;

  @override
  Future<RentList<RentReceipt>> fetch() async {
    final read = await _read.receipts(organization);
    return RentList(items: read.items, truncated: read.truncated);
  }

  Future<WriteResult> issuePending() async {
    _report = null;
    final result = await write('issue-pending', (key) async {
      _report = await _writes.issuePendingReceipts(
        organization,
        idempotencyKey: key,
      );
    });
    if (result is WriteDone) await load();
    return result;
  }
}
