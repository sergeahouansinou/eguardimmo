import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/incident.dart';
import '../models/incident_drafts.dart';
import '../models/incident_enums.dart';

/// Incidents de l'agence. Les écritures renvoient l'incident tel que le
/// serveur l'a enregistré ; le statut et la date de résolution restent les siens.
class const IncidentsService(final ApiClient _api) {
  Future<IncidentsPage> list(String organization) async {
    final items = <Incident>[];
    IncidentCounts? counts;
    String? cursor;
    for (var page = 0; page < CursorPages.maxPages; page++) {
      final body = Json.object(
        await _api.get(
          _base(organization),
          query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
        ),
        'incidents',
      );
      items.addAll([
        for (final entry in Json.dataList(body, 'incidents'))
          Incident.fromJson(Json.object(entry, 'incident')),
      ]);
      final meta = Json.child(body, 'meta');
      counts ??= IncidentCounts.fromJson(Json.child(meta, 'counts'));
      cursor = Json.stringOrNull(meta, 'next_cursor');
      if (cursor == null) return IncidentsPage(items: items, counts: counts);
    }
    throw const ListTruncatedException();
  }

  Future<Incident?> latest(String organization) async {
    final page = CursorPages.parse(
      await _api.get(_base(organization), query: {'per_page': 1}),
      'incidents',
      Incident.fromJson,
    );
    return page.items.firstOrNull;
  }

  Future<IncidentDetail> detail(String organization, String id) async =>
      IncidentDetail.fromJson(
        Json.data(
          await _api.get('${_base(organization)}/${PathIds.uuid(id)}'),
          'incident',
        ),
      );

  Future<List<InspectionElement>> elements(String organization) async => [
    for (final entry in Json.dataList(
      await _api.get('${_base(organization)}/elements', query: {'limit': 100}),
      'éléments d’inspection',
    ))
      InspectionElement.fromJson(Json.object(entry, 'élément')),
  ];

  Future<Incident> create(
    String organization,
    IncidentDraft draft, {
    required String clientId,
  }) async => Incident.fromJson(
    Json.data(
      await _api.post(
        _base(organization),
        body: {...draft.toJson(), 'client_id': clientId},
      ),
      'incident',
    ),
  );

  Future<Incident> changeStatus(
    String organization,
    String id,
    IncidentStatus status, {
    required int lockVersion,
  }) async => Incident.fromJson(
    Json.data(
      await _api.patch(
        '${_base(organization)}/${PathIds.uuid(id)}/status',
        body: {'status': status.key, 'lock_version': lockVersion},
      ),
      'incident',
    ),
  );

  Future<void> delete(String organization, String id) async {
    await _api.delete('${_base(organization)}/${PathIds.uuid(id)}');
  }

  Future<IncidentTask> createTask(
    String organization,
    String id,
    CorrectiveTaskDraft draft, {
    required String clientId,
  }) async => IncidentTask.fromJson(
    Json.data(
      await _api.post(
        '${_base(organization)}/${PathIds.uuid(id)}/tasks',
        body: {...draft.toJson(), 'client_id': clientId},
      ),
      'tâche corrective',
    ),
  );

  String _base(String organization) =>
      '/org/${PathIds.segment(organization)}/incidents';
}
