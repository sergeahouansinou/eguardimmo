import '../../../core/state/async_view_model.dart';
import '../models/owner_document.dart';
import '../models/owner_payout.dart';
import '../models/property_entry.dart';
import '../services/owner_service.dart';

class OwnerPayoutsViewModel(
  final OwnerService _service,
  final String agencyId, {
  super.logger,
}) extends AsyncViewModel<PayoutsPage> {
  @override
  Future<PayoutsPage> fetch() => _service.payouts(agencyId);
}

class OwnerPropertiesViewModel(
  final OwnerService _service,
  final String agencyId, {
  super.logger,
}) extends AsyncViewModel<List<PropertyEntry>> {
  @override
  Future<List<PropertyEntry>> fetch() async {
    final units = _service.properties(agencyId);
    final home = _service.home(agencyId);
    await Future.wait<Object?>([units, home]);
    return PropertyEntry.merge(await units, await home);
  }
}

class OwnerDocumentsViewModel(
  final OwnerService _service,
  final String agencyId, {
  super.logger,
}) extends AsyncViewModel<List<OwnerDocument>> {
  @override
  Future<List<OwnerDocument>> fetch() => _service.documents(agencyId);
}
