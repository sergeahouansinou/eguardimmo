import '../../../../core/services/api_client.dart';
import '../../../../core/utils/cursor_pages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/json_reader.dart';
import '../../../../core/utils/path_ids.dart';
import '../models/intervention_visit.dart';
import '../models/planning_drafts.dart';
import '../models/planning_enums.dart';
import '../models/planning_event.dart';
import '../models/planning_task.dart';

/// Agenda et tâches de l'agence. Les écritures renvoient la ressource telle
/// que le serveur l'a enregistrée ; rien n'est déduit côté application.
class const PlanningService(final ApiClient _api) {
  Future<List<EventOccurrence>> occurrences(
    String organization, {
    required DateTime from,
    required DateTime to,
    EventKind? kind,
    bool mineOnly = false,
  }) async => [
    for (final entry in Json.dataList(
      await _api.get(
        '${_planning(organization)}/events',
        query: {
          'from': Formatters.isoDate(from),
          'to': Formatters.isoDate(to),
          'kind': ?kind?.key,
          if (mineOnly) 'collaborator': 'me',
        },
      ),
      'événements',
    ))
      EventOccurrence.fromJson(Json.object(entry, 'occurrence')),
  ];

  Future<PlanningEvent> event(String organization, String id) async =>
      PlanningEvent.fromJson(
        Json.data(
          await _api.get(
            '${_planning(organization)}/events/${PathIds.uuid(id)}',
          ),
          'événement',
        ),
      );

  Future<PlanningEvent> createEvent(
    String organization,
    EventDraft draft,
  ) async => PlanningEvent.fromJson(
    Json.data(
      await _api.post(
        '${_planning(organization)}/events',
        body: draft.toJson(),
      ),
      'événement',
    ),
  );

  Future<PlanningEvent> updateEvent(
    String organization,
    String id,
    EventDraft draft, {
    required int lockVersion,
  }) async => PlanningEvent.fromJson(
    Json.data(
      await _api.patch(
        '${_planning(organization)}/events/${PathIds.uuid(id)}',
        body: {'lock_version': lockVersion, ...draft.toJson()},
      ),
      'événement',
    ),
  );

  Future<PlanningEvent> cancelEvent(String organization, String id) async =>
      PlanningEvent.fromJson(
        Json.data(
          await _api.post(
            '${_planning(organization)}/events/${PathIds.uuid(id)}/cancel',
          ),
          'événement',
        ),
      );

  Future<TaskList> tasks(
    String organization, {
    TaskTab? tab,
    DateTime? dueFrom,
    DateTime? dueTo,
  }) async {
    TaskTabCounts? counts;
    final tasks = await CursorPages.collect((cursor) async {
      final page = _taskPage(
        await _api.get(
          '${_planning(organization)}/tasks',
          query: {
            'tab': ?tab?.key,
            if (dueFrom != null) 'due_from': Formatters.isoDate(dueFrom),
            if (dueTo != null) 'due_to': Formatters.isoDate(dueTo),
            'per_page': CursorPages.pageSize,
            'cursor': ?cursor,
          },
        ),
      );
      counts ??= page.counts;
      return (items: page.tasks, nextCursor: page.nextCursor);
    });
    return TaskList(tasks: tasks, counts: counts!);
  }

  Future<PlanningTask> task(String organization, String id) async =>
      PlanningTask.fromJson(
        Json.data(
          await _api.get(
            '${_planning(organization)}/tasks/${PathIds.uuid(id)}',
          ),
          'tâche',
        ),
      );

  /// `clientId` est la clé d'idempotence : un renvoi du même contenu rend la
  /// même tâche, un contenu différent est refusé (409).
  Future<PlanningTask> createTask(
    String organization,
    TaskDraft draft, {
    required String clientId,
  }) async => PlanningTask.fromJson(
    Json.data(
      await _api.post(
        '${_planning(organization)}/tasks',
        body: {...draft.toJson(), 'client_id': clientId},
      ),
      'tâche',
    ),
  );

  Future<PlanningTask> updateTask(
    String organization,
    String id,
    TaskDraft draft, {
    required int lockVersion,
  }) async => PlanningTask.fromJson(
    Json.data(
      await _api.patch(
        '${_planning(organization)}/tasks/${PathIds.uuid(id)}',
        body: {'lock_version': lockVersion, ...draft.toJson()},
      ),
      'tâche',
    ),
  );

  Future<PlanningTask> cancelTask(String organization, String id) =>
      _taskAction(organization, id, 'cancel');

  Future<PlanningTask> completeTask(String organization, String id) =>
      _taskAction(organization, id, 'complete');

  Future<PlanningTask> reopenTask(String organization, String id) =>
      _taskAction(organization, id, 'reopen');

  Future<int> bulkComplete(String organization, List<String> ids) =>
      _bulk(organization, 'complete', {'ids': _uuids(ids)});

  Future<int> bulkPostpone(
    String organization,
    List<String> ids,
    DateTime dueOn,
  ) => _bulk(organization, 'postpone', {
    'ids': _uuids(ids),
    'due_on': Formatters.isoDate(dueOn),
  });

  Future<int> bulkAssign(
    String organization,
    List<String> ids,
    String assigneeUserId,
  ) => _bulk(organization, 'assign', {
    'ids': _uuids(ids),
    'assignee_user_id': PathIds.uuid(assigneeUserId),
  });

  Future<List<InterventionVisit>> interventionVisits(
    String organization, {
    required DateTime from,
    required DateTime to,
  }) async {
    final interventions = await CursorPages.collect(
      (cursor) async => CursorPages.parse(
        await _api.get(
          '/org/${PathIds.segment(organization)}/interventions',
          query: {
            'due_from': Formatters.isoDate(from),
            'due_to': Formatters.isoDate(to),
            'per_page': CursorPages.pageSize,
            'cursor': ?cursor,
          },
        ),
        'interventions',
        InterventionVisit.fromIntervention,
      ),
    );
    return [for (final visits in interventions) ...visits];
  }

  Future<PlanningTask> _taskAction(
    String organization,
    String id,
    String action,
  ) async => PlanningTask.fromJson(
    Json.data(
      await _api.post(
        '${_planning(organization)}/tasks/${PathIds.uuid(id)}/$action',
      ),
      'tâche',
    ),
  );

  Future<int> _bulk(
    String organization,
    String action,
    Map<String, Object?> body,
  ) async => Json.integer(
    Json.data(
      await _api.post(
        '${_planning(organization)}/tasks/bulk/$action',
        body: body,
      ),
      'actions groupées',
    ),
    'count',
  );

  ({List<PlanningTask> tasks, TaskTabCounts counts, String? nextCursor})
  _taskPage(Object? body) {
    final root = Json.object(body, 'tâches');
    final meta = Json.child(root, 'meta');
    return (
      tasks: [
        for (final entry in Json.dataList(root, 'tâches'))
          PlanningTask.fromJson(Json.object(entry, 'tâche')),
      ],
      counts: TaskTabCounts.fromJson(Json.child(meta, 'tabs')),
      nextCursor: Json.stringOrNull(meta, 'next_cursor'),
    );
  }

  List<String> _uuids(List<String> ids) => [
    for (final id in ids) PathIds.uuid(id),
  ];

  String _planning(String organization) =>
      '/org/${PathIds.segment(organization)}/planning';
}
