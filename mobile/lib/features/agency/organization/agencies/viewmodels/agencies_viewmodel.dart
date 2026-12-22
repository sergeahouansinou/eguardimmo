import '../../../../../core/state/async_view_model.dart';
import '../../models/agency_entry.dart';
import '../../services/organization_service.dart';

class AgenciesViewModel(final OrganizationService _service, {super.logger})
    extends AsyncViewModel<List<AgencyEntry>> {
  @override
  Future<List<AgencyEntry>> fetch() => _service.agencies();
}
