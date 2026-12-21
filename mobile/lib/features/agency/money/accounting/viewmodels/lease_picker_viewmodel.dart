import '../../../models/portfolio.dart';
import '../../../services/agency_service.dart';
import 'accounting_loader.dart';

class LeasePickerViewModel(
  final AgencyService _service,
  final String organization, {
  super.logger,
}) extends AccountingLoader<List<AgencyLease>> {
  @override
  Future<List<AgencyLease>> fetch() => _service.leases(organization);
}
