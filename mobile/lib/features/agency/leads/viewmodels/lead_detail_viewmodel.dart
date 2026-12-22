import '../../../../core/state/async_view_model.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../models/agency_lead.dart';
import '../models/lead_enums.dart';
import '../services/agency_leads_service.dart';

class LeadDetailViewModel(
  final AgencyLeadsService _service,
  final String organization,
  final String id, {
  super.logger,
}) extends AsyncViewModel<AgencyLead> with IdempotentWrites<AgencyLead> {
  @override
  Future<AgencyLead> fetch() => _service.one(organization, id);

  Future<WriteResult> setStatus(LeadStatus status) {
    final current = state.dataOrNull;
    if (current == null || current.status == status) {
      return Future.value(const WriteIgnored());
    }
    return write('status|$id|${status.key}', (_) async {
      final updated = status == LeadStatus.answered
          ? await _service.answer(organization, id)
          : await _service.reopen(organization, id);
      replaceData(updated);
    });
  }
}
