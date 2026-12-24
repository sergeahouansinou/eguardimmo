import '../../../../core/state/async_view_model.dart';
import '../../models/agency_intervention.dart';
import '../models/request_enums.dart';
import '../models/request_stats.dart';
import '../models/service_request.dart';
import '../services/service_requests_service.dart';

enum RequestsTab(final String label) {
  requests('Demandes'),
  stats('Stats'),
}

class RequestsListViewModel(
  final ServiceRequestsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<ServiceRequestsData> {
  RequestFilter _filter = RequestFilter.all;
  RequestsTab _tab = RequestsTab.requests;
  InterventionPriority? _priority;
  bool _overdueOnly = false;
  String _search = '';

  RequestFilter get filter => _filter;
  RequestsTab get tab => _tab;
  InterventionPriority? get priority => _priority;
  bool get overdueOnly => _overdueOnly;
  bool get hasAdvancedFilters => _priority != null || _overdueOnly;

  @override
  Future<ServiceRequestsData> fetch() => _service.load(organization);

  List<ServiceRequest> visible(ServiceRequestsData data, DateTime today) {
    final needle = _search.trim().toLowerCase();
    return [
      for (final request in data.items)
        if (_filter.accepts(request.status) &&
            (_priority == null || request.priority == _priority) &&
            (!_overdueOnly || request.isOverdue(today)) &&
            (needle.isEmpty ||
                [
                  request.title,
                  request.unitReference,
                  request.reference,
                ].any((text) => text.toLowerCase().contains(needle))))
          request,
    ];
  }

  RequestStats stats(ServiceRequestsData data, DateTime today) =>
      RequestStats.of(data, today);

  void selectFilter(RequestFilter value) {
    if (value == _filter) return;
    _filter = value;
    notifySafely();
  }

  void selectTab(RequestsTab value) {
    if (value == _tab) return;
    _tab = value;
    notifySafely();
  }

  void setSearch(String value) {
    if (value == _search) return;
    _search = value;
    notifySafely();
  }

  void applyAdvanced({
    required InterventionPriority? priority,
    required bool overdueOnly,
  }) {
    _priority = priority;
    _overdueOnly = overdueOnly;
    notifySafely();
  }
}
