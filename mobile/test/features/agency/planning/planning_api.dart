import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'planning_fixtures.dart';

String get planning => '/org/$agencyOrgId/planning';

List<Map<String, Object?>> _tasksOf(Map<String, Object?> query) {
  final all = (fixtureData('tasks')['data']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final status = query['status'];
  final term = (query['q'] as String?)?.toLowerCase();
  return [
    for (final task in all)
      if (status != null
          ? task['status'] == status
          : query['with_cancelled'] == 1 || task['status'] != 'cancelled')
        if (query['overdue'] != 1 ||
            (task['status'] == 'open' && task['is_overdue'] == true))
          if (query['assignee'] != 'me' ||
              task['assignee_user_id'] == selfUserId)
            if (term == null ||
                (task['title']! as String).toLowerCase().contains(term))
              if (query['due_from'] == null ||
                  (task['due_on']! as String).compareTo(
                        query['due_from']! as String,
                      ) >=
                      0)
                if (query['due_to'] == null ||
                    (task['due_on']! as String).compareTo(
                          query['due_to']! as String,
                        ) <=
                        0)
                  task,
  ];
}

/// Serveur du planning : lectures depuis les fixtures qui reproduisent les
/// Resources du backend, écritures qui répondent comme elles. `script` impose
/// la réponse suivante d'une route (`METHODE /chemin`, ou
/// `METHODE /chemin?cle=valeur`), consommée dans l'ordre ; une valeur
/// `Exception` est levée par le client.
class PlanningApi() {
  final Map<String, List<Object?>> script = {};
  String roles = 'agency/roles_manager';

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final query = call.query ?? const <String, Object?>{};
    for (final key in [
      for (final entry in query.entries)
        '${call.method} $rest?${entry.key}=${entry.value}',
      '${call.method} $rest',
    ]) {
      final queued = script[key];
      if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    }
    return switch (call.method) {
      'GET' => _read(rest, query),
      'DELETE' => null,
      _ => _write(rest, call.body),
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    return switch (rest) {
      '/planning/events' => apiFixture('agency/planning/occurrences'),
      '/planning/events/$eventId' => apiFixture('agency/planning/event'),
      '/planning/events/$allDayEventId' => apiFixture(
        'agency/planning/event_all_day',
      ),
      '/planning/tasks' => {...fixtureData('tasks'), 'data': _tasksOf(query)},
      '/planning/tasks/$taskId' => apiFixture('agency/planning/task'),
      '/planning/tasks/$doneTaskId' => apiFixture('agency/planning/task_done'),
      '/planning/tasks/$overdueTaskId' => apiFixture(
        'agency/planning/task_unassigned_overdue',
      ),
      '/planning/tasks/$cancelledTaskId' => apiFixture(
        'agency/planning/task_cancelled',
      ),
      '/planning/services' => apiFixture('agency/planning/team_services'),
      '/planning/services/$serviceId' => apiFixture(
        'agency/planning/team_service_published',
      ),
      '/planning/services/$draftServiceId' => apiFixture(
        'agency/planning/team_service_draft',
      ),
      '/planning/assignments' => apiFixture('agency/planning/team_assignments'),
      '/planning/assignments/$assignmentId' => apiFixture(
        'agency/planning/team_assignment',
      ),
      '/planning/unavailabilities' => apiFixture(
        'agency/planning/team_unavailabilities',
      ),
      '/planning/unavailabilities/$unavailabilityId' => apiFixture(
        'agency/planning/team_unavailability_pending',
      ),
      '/planning/unavailabilities/$approvedUnavailabilityId' => apiFixture(
        'agency/planning/team_unavailability_approved',
      ),
      '/planning/team/stats' => apiFixture('agency/planning/team_stats'),
      '/members' => apiFixture('agency/planning/members'),
      '/interventions' => apiFixture('agency/planning/interventions_visits'),
      '/properties' => apiFixture('agency/properties'),
      '/units' => apiFixture('agency/planning/units'),
      '/parties' => apiFixture('agency/planning/parties'),
      '/roles' => apiFixture(roles),
      _ => null,
    };
  }

  Object? _write(String rest, Object? body) {
    if (rest.startsWith('/planning/tasks/bulk/')) {
      final ids = (body! as Map<String, Object?>)['ids']! as List<Object?>;
      return {
        'data': {'count': ids.length},
      };
    }
    return switch (rest) {
      '/planning/events' => apiFixture('agency/planning/event'),
      '/planning/events/$eventId' => apiFixture(
        'agency/planning/event_patched',
      ),
      '/planning/events/$eventId/cancel' => apiFixture(
        'agency/planning/event_cancelled',
      ),
      '/planning/tasks' => apiFixture('agency/planning/task'),
      '/planning/tasks/$taskId' => apiFixture('agency/planning/task'),
      '/planning/tasks/$taskId/complete' => apiFixture(
        'agency/planning/task_done',
      ),
      '/planning/tasks/$taskId/cancel' => apiFixture(
        'agency/planning/task_cancelled',
      ),
      '/planning/tasks/$taskId/reopen' => apiFixture('agency/planning/task'),
      '/planning/tasks/$doneTaskId/reopen' => apiFixture(
        'agency/planning/task',
      ),
      '/planning/services' => apiFixture(
        'agency/planning/team_service_created',
      ),
      '/planning/services/$draftServiceId/publish' => apiFixture(
        'agency/planning/team_service_published',
      ),
      '/planning/assignments' => apiFixture(
        'agency/planning/team_assignment_created',
      ),
      '/planning/unavailabilities' => apiFixture(
        'agency/planning/team_unavailability_created',
      ),
      '/planning/unavailabilities/$unavailabilityId/approve' => apiFixture(
        'agency/planning/team_unavailability_approved',
      ),
      _ => null,
    };
  }
}
