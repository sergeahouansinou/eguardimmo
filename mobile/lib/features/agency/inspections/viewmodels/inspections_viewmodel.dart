import '../../../../core/state/async_view_model.dart';
import '../models/inspection.dart';
import '../models/inspection_row.dart';
import '../services/agency_inspections_service.dart';

/// Liste des états des lieux d'un sens (check-in ou check-out), filtrée par
/// statut sur ce qui est chargé.
class InspectionsViewModel(
  final AgencyInspectionsService _service,
  final String organization,
  final InspectionKind kind, {
  final String? leaseId,
  super.logger,
}) extends AsyncViewModel<List<InspectionRow>> {
  InspectionStatus? _status;

  InspectionStatus? get status => _status;

  void selectStatus(InspectionStatus? value) {
    _status = value;
    notifySafely();
  }

  List<InspectionRow> visible(List<InspectionRow> rows) => [
    for (final row in rows)
      if (_status == null || row.status == _status) row,
  ];

  @override
  Future<List<InspectionRow>> fetch() =>
      _service.rows(organization, leaseId: leaseId, kind: kind);
}
