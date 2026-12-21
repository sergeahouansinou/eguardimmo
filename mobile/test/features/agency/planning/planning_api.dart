import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'planning_fixtures.dart';

String get planning => '/org/$agencyOrgId/planning';

List<Map<String, Object?>> _tasksOf(String tab) {
  final all = (fixtureData('tasks')['data']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final done = tab == 'done';
  return [
    for (final task in all)
      if ((task['status'] == 'done') == done) task,
  ];
}

/// Serveur du planning : lectures depuis les fixtures capturées sur le
/// staging, écritures qui répondent comme les vraies Resources. `script`
/// impose la réponse suivante d'une route (`METHODE /chemin`), consommée dans
/// l'ordre ; une valeur `Exception` est levée par le client.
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
    return call.method == 'GET' ? _read(rest, query) : _write(rest, call.body);
  }

  Object? _read(String rest, Map<String, Object?> query) {
    return switch (rest) {
      '/planning/events' => apiFixture('agency/planning/occurrences'),
      '/planning/events/$eventId' => apiFixture('agency/planning/event'),
      '/planning/events/$allDayEventId' => apiFixture(
        'agency/planning/event_all_day',
      ),
      '/planning/tasks' => {
        ...fixtureData('tasks'),
        'data': _tasksOf(query['tab'] as String? ?? 'mine'),
      },
      '/planning/tasks/$taskId' => apiFixture('agency/planning/task'),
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
      _ => null,
    };
  }
}
