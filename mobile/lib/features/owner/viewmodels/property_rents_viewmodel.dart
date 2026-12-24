import '../../../core/state/async_view_model.dart';
import '../models/property_month.dart';
import '../services/owner_service.dart';

/// Les cinq mois qui précèdent [currentMonth] pour un bien, du plus récent au
/// plus ancien ; un mois sans ligne pour ce bien est omis.
class PropertyRentsViewModel(
  final OwnerService _service,
  final String agencyId,
  final String mandantName,
  final String unitId,
  final DateTime currentMonth, {
  super.logger,
}) extends AsyncViewModel<List<PropertyMonth>> {
  static const months = 5;

  @override
  Future<List<PropertyMonth>> fetch() async {
    final rents = await Future.wait([
      for (var back = 1; back <= months; back++)
        _service.rentMonth(
          agencyId,
          mandantName,
          DateTime(currentMonth.year, currentMonth.month - back),
        ),
    ]);
    return PropertyMonth.collect(rents, unitId);
  }
}
