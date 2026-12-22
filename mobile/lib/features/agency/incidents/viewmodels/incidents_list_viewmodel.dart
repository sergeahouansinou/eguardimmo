import '../../../../core/state/async_view_model.dart';
import '../models/incident.dart';
import '../models/incident_enums.dart';
import '../services/incidents_service.dart';

class IncidentsListViewModel(
  final IncidentsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<IncidentsPage> {
  IncidentStatus? _status;
  String _search = '';

  IncidentStatus? get status => _status;
  String get search => _search;

  @override
  Future<IncidentsPage> fetch() => _service.list(organization);

  List<Incident> visible(IncidentsPage page) => [
    for (final incident in page.items)
      if ((_status == null || incident.status == _status) &&
          incident.matches(_search))
        incident,
  ];

  void selectStatus(IncidentStatus? value) {
    if (value == _status) return;
    _status = value;
    notifySafely();
  }

  void setSearch(String value) {
    if (value == _search) return;
    _search = value;
    notifySafely();
  }
}
