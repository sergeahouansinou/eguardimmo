import '../../../../core/state/async_view_model.dart';
import '../models/inspection_row.dart';
import '../services/agency_inspections_service.dart';

class InspectionsViewModel(
  final AgencyInspectionsService _service,
  final String organization, {
  final String? leaseId,
  super.logger,
}) extends AsyncViewModel<List<InspectionRow>> {
  @override
  Future<List<InspectionRow>> fetch() =>
      _service.rows(organization, leaseId: leaseId);
}
