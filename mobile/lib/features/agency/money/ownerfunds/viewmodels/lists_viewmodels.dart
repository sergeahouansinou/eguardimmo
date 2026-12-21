import '../../../../../core/state/async_view_model.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../models/payout_batch.dart';
import '../models/payouts_overview.dart';
import '../services/owner_funds_reporting_service.dart';
import '../services/payout_service.dart';

class BatchesViewModel(
  final PayoutService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<PayoutBatch>> {
  @override
  Future<List<PayoutBatch>> fetch() => _service.batches(organization);
}

class PayoutHistoryViewModel(
  final OwnerFundsReportingService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<PayoutHistoryEntry>> {
  @override
  Future<List<PayoutHistoryEntry>> fetch() => CursorPages.collect(
    (cursor) => _service.history(organization, cursor: cursor),
  );
}
