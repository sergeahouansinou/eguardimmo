import '../models/accounting_period.dart';
import '../services/accounting_service.dart';
import 'accounting_loader.dart';

class PeriodsViewModel(
  final AccountingService _service,
  final String organization, {
  super.logger,
}) extends AccountingLoader<List<AccountingPeriod>> {
  @override
  Future<List<AccountingPeriod>> fetch() async =>
      (await _service.periods(organization))
        ..sort((a, b) => b.start.compareTo(a.start));
}
