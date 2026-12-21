import '../../../../../core/services/api_client.dart';
import '../../../../../core/utils/cursor_pages.dart';
import '../../../../../core/utils/json_reader.dart';
import '../../../../../core/utils/path_ids.dart';
import '../models/lead.dart';

class const LeadsService(final ApiClient _api) {
  static const pageSize = 25;

  Future<CursorPage<Lead>> page(
    String organization, {
    LeadStatus? status,
    String? cursor,
  }) async => CursorPages.parse(
    await _api.get(
      _leads(organization),
      query: {'status': ?status?.key, 'per_page': pageSize, 'cursor': ?cursor},
    ),
    'demandes',
    Lead.fromJson,
  );

  Future<Lead> answer(
    String organization,
    String id, {
    String? eventId,
  }) async => Lead.fromJson(
    Json.data(
      await _api.post(
        '${_leads(organization)}/${PathIds.uuid(id)}/answer',
        body: {'event_id': eventId == null ? null : PathIds.uuid(eventId)},
      ),
      'demande',
    ),
  );

  String _leads(String organization) =>
      '/org/${PathIds.segment(organization)}/listings/leads';
}
