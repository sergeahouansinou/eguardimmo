import '../../../core/state/async_view_model.dart';
import '../models/owner_dashboard.dart';
import '../models/owner_mandate.dart';
import '../services/owner_service.dart';

class OwnerHomeViewModel(
  final OwnerService _service,
  final String agencyId, {
  super.logger,
}) extends AsyncViewModel<OwnerDashboard> {
  static const chartMonths = 6;

  @override
  Future<OwnerDashboard> fetch() async {
    final home = await _service.home(agencyId);
    final first = home.monthStart;
    final rents = Future.wait([
      for (var back = chartMonths - 1; back >= 0; back--)
        _service.rentMonth(
          agencyId,
          home.mandantName,
          DateTime(first.year, first.month - back),
        ),
    ]);
    final mandateId = home.mandate?.id;
    final Future<OwnerMandate?> mandate = mandateId == null
        ? Future.value()
        : _service.mandate(mandateId);
    await Future.wait<Object?>([rents, mandate]);
    return OwnerDashboard(
      home: home,
      months: await rents,
      mandate: await mandate,
    );
  }
}
