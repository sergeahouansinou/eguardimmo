import '../../../../core/display/list_display_options.dart';
import '../../../../core/state/async_view_model.dart';
import '../models/agency_lead.dart';
import '../models/lead_enums.dart';
import '../services/agency_leads_service.dart';

class LeadsListViewModel(
  final AgencyLeadsService _service,
  final String organization, {
  super.logger,
}) extends AsyncViewModel<List<AgencyLead>> {
  LeadFilter _filter = LeadFilter.all;
  String _query = '';

  LeadFilter get filter => _filter;

  @override
  Future<List<AgencyLead>> fetch() => _service.list(organization);

  List<AgencyLead> get all => state.dataOrNull ?? const [];

  int count(LeadFilter filter) => filter.status == null
      ? all.length
      : all.where((lead) => lead.status == filter.status).length;

  List<AgencyLead> get visible {
    final needle = ListDisplaySpec.fold(_query);
    return [
      for (final lead in all)
        if ((_filter.status == null || lead.status == _filter.status) &&
            (needle.isEmpty ||
                ListDisplaySpec.fold(
                  '${lead.requesterName} ${lead.listing.nameAndCity} ${lead.email ?? ''}',
                ).contains(needle)))
          lead,
    ];
  }

  void setFilter(LeadFilter value) {
    _filter = value;
    notifySafely();
  }

  void search(String value) {
    _query = value;
    notifySafely();
  }
}
