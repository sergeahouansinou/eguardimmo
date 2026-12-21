import '../../../../../core/state/async_view_model.dart';
import '../models/tax_rate.dart';
import '../services/intervention_work_service.dart';

class TaxRatesViewModel(
  final InterventionWorkService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<TaxRateOption>> {
  @override
  Future<List<TaxRateOption>> fetch() => _service.taxRates(organization);
}
