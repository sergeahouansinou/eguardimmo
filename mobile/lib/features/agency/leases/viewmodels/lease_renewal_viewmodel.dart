import '../../../../core/services/api_exception.dart';
import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/utils/api_error_text.dart';
import '../models/lease_detail.dart';
import '../services/leases_service.dart';
import 'lease_writes.dart';

class LeaseRenewalViewModel(
  final LeasesService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<Lease> with LeaseWrites<Lease> {
  @override
  String messageFor(ApiException error) => ApiErrorText.of(error);

  @override
  Future<Lease> fetch() => _service.lease(organization, id);

  Future<WriteResult> renew({
    required int durationMonths,
    required List<TermChange> changes,
  }) async {
    final lease = state.dataOrNull;
    if (lease == null) return const WriteIgnored();
    final result = await guarded(
      () => _service.renew(
        organization,
        id,
        lockVersion: lease.lockVersion,
        durationMonths: durationMonths,
        changes: changes,
      ),
    );
    if (result is WriteDone ||
        (result is WriteRefused && result.status == 409)) {
      await load();
    }
    return result;
  }
}
