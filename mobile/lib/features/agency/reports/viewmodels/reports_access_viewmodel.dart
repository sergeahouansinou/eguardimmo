import '../../../../core/state/async_view_model.dart';
import '../models/reports_access.dart';
import '../services/reports_access_service.dart';

class ReportsAccessViewModel(
  final ReportsAccessService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ReportsAccess> {
  @override
  Future<ReportsAccess> fetch() => _service.access(organization);
}
