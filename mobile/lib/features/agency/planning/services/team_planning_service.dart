import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/team_assignment.dart';
import '../models/team_service.dart';
import '../models/team_stats.dart';
import '../models/team_unavailability.dart';

/// Planning d'équipe : services, affectations et indisponibilités. Les
/// écritures renvoient la ressource telle que le serveur l'a enregistrée.
class const TeamPlanningService(final ApiClient _api) {
  Future<List<TeamService>> services(String organization) =>
      CursorPages.collect(
        (cursor) async => CursorPages.parse(
          await _api.get(
            '${_planning(organization)}/services',
            query: {'per_page': CursorPages.pageSize, 'cursor': ?cursor},
          ),
          'services',
          TeamService.fromJson,
        ),
      );

  Future<TeamService> service(String organization, String id) async =>
      TeamService.fromJson(
        Json.data(
          await _api.get(
            '${_planning(organization)}/services/${PathIds.uuid(id)}',
          ),
          'service',
        ),
      );

  Future<TeamService> createService(
    String organization,
    ServiceDraft draft,
  ) async => TeamService.fromJson(
    Json.data(
      await _api.post(
        '${_planning(organization)}/services',
        body: draft.toJson(),
      ),
      'service',
    ),
  );

  Future<TeamService> publishService(String organization, String id) async =>
      TeamService.fromJson(
        Json.data(
          await _api.post(
            '${_planning(organization)}/services/${PathIds.uuid(id)}/publish',
          ),
          'service',
        ),
      );

  Future<void> deleteService(String organization, String id) =>
      _api.delete('${_planning(organization)}/services/${PathIds.uuid(id)}');

  /// Période semi-ouverte [from, to) de 62 jours au plus.
  Future<List<TeamAssignment>> assignments(
    String organization, {
    required DateTime from,
    required DateTime to,
  }) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_planning(organization)}/assignments',
        query: {'from': Formatters.isoDate(from), 'to': Formatters.isoDate(to)},
      ),
      'affectations',
    ))
      TeamAssignment.fromJson(Json.object(entry, 'affectation')),
  ];

  Future<TeamAssignment> assignment(String organization, String id) async =>
      TeamAssignment.fromJson(
        Json.data(
          await _api.get(
            '${_planning(organization)}/assignments/${PathIds.uuid(id)}',
          ),
          'affectation',
        ),
      );

  Future<TeamAssignment> createAssignment(
    String organization,
    AssignmentDraft draft,
  ) async => TeamAssignment.fromJson(
    Json.data(
      await _api.post(
        '${_planning(organization)}/assignments',
        body: draft.toJson(Formatters.isoDate(draft.onDate)),
      ),
      'affectation',
    ),
  );

  Future<void> deleteAssignment(String organization, String id) =>
      _api.delete('${_planning(organization)}/assignments/${PathIds.uuid(id)}');

  /// Sans période, toutes les indisponibilités ; avec, celles qui touchent
  /// [from, to).
  Future<List<TeamUnavailability>> unavailabilities(
    String organization, {
    DateTime? from,
    DateTime? to,
  }) => CursorPages.collect(
    (cursor) async => CursorPages.parse(
      await _api.get(
        '${_planning(organization)}/unavailabilities',
        query: {
          if (from != null) 'from': Formatters.isoDate(from),
          if (to != null) 'to': Formatters.isoDate(to),
          'per_page': CursorPages.pageSize,
          'cursor': ?cursor,
        },
      ),
      'indisponibilités',
      TeamUnavailability.fromJson,
    ),
  );

  Future<TeamUnavailability> unavailability(
    String organization,
    String id,
  ) async => TeamUnavailability.fromJson(
    Json.data(
      await _api.get(
        '${_planning(organization)}/unavailabilities/${PathIds.uuid(id)}',
      ),
      'indisponibilité',
    ),
  );

  Future<TeamUnavailability> createUnavailability(
    String organization,
    UnavailabilityDraft draft,
  ) async => TeamUnavailability.fromJson(
    Json.data(
      await _api.post(
        '${_planning(organization)}/unavailabilities',
        body: draft.toJson(
          Formatters.isoDate(draft.startOn),
          Formatters.isoDate(draft.endOn),
        ),
      ),
      'indisponibilité',
    ),
  );

  Future<TeamUnavailability> approveUnavailability(
    String organization,
    String id,
  ) async => TeamUnavailability.fromJson(
    Json.data(
      await _api.post(
        '${_planning(organization)}/unavailabilities/${PathIds.uuid(id)}/approve',
      ),
      'indisponibilité',
    ),
  );

  Future<void> deleteUnavailability(String organization, String id) =>
      _api.delete(
        '${_planning(organization)}/unavailabilities/${PathIds.uuid(id)}',
      );

  /// Compteurs ; les affectations « de la période » le sont pour [from, to).
  Future<TeamStats> stats(
    String organization, {
    required DateTime from,
    required DateTime to,
  }) async => TeamStats.fromJson(
    Json.data(
      await _api.get(
        '${_planning(organization)}/team/stats',
        query: {'from': Formatters.isoDate(from), 'to': Formatters.isoDate(to)},
      ),
      'statistiques',
    ),
  );

  String _planning(String organization) =>
      '/org/${PathIds.segment(organization)}/planning';
}
