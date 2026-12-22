import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/agency_lead.dart';

class const AgencyLeadsService(final ApiClient _api) {
  Future<List<AgencyLead>> list(String organization) =>
      CursorPages.collect<AgencyLead>(
        (cursor) async => CursorPages.parse(
          await _api.get(
            _leads(organization),
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'leads',
          AgencyLead.fromJson,
        ),
      );

  Future<AgencyLead> one(String organization, String id) async =>
      AgencyLead.fromJson(
        Json.data(await _api.get(_lead(organization, id)), 'lead'),
      );

  Future<AgencyLead> answer(String organization, String id) async =>
      AgencyLead.fromJson(
        Json.data(await _api.post('${_lead(organization, id)}/answer'), 'lead'),
      );

  Future<AgencyLead> reopen(String organization, String id) async =>
      AgencyLead.fromJson(
        Json.data(await _api.post('${_lead(organization, id)}/reopen'), 'lead'),
      );

  Future<AgencyLead> create(
    String organization,
    Map<String, Object?> body,
  ) async => AgencyLead.fromJson(
    Json.data(await _api.post(_leads(organization), body: body), 'lead'),
  );

  String _leads(String organization) =>
      '/org/${PathIds.segment(organization)}/listings/leads';

  String _lead(String organization, String id) =>
      '${_leads(organization)}/${PathIds.uuid(id)}';
}
