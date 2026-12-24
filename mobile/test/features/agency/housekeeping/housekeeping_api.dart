import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'housekeeping_fixtures.dart';

String get housekeeping => '/org/$agencyOrgId/housekeeping';

const _byId = {
  pendingTaskId: 'task_pending',
  inProgressTaskId: 'task_in_progress',
  completedTaskId: 'task_completed',
  inspectedTaskId: 'task_inspected',
};

const _transitions = {
  'start': 'task_in_progress',
  'complete': 'task_completed',
  'inspect': 'task_inspected',
  'reopen': 'task_in_progress',
  'cancel': 'task_cancelled',
};

/// Serveur du ménage : lectures depuis les fixtures qui reproduisent les
/// Resources du backend, écritures qui répondent comme elles. `script` impose
/// la réponse suivante d'une route (`METHODE /chemin`, ou
/// `METHODE /chemin?cle=valeur`), consommée dans l'ordre.
class HousekeepingApi() {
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
      'POST' => _post(rest),
      'PATCH' => apiFixture('agency/housekeeping/task_in_progress_ticked'),
      _ => null,
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    if (rest.startsWith('/housekeeping/tasks/')) {
      final name = _byId[rest.substring('/housekeeping/tasks/'.length)];
      return name == null ? null : apiFixture('agency/housekeeping/$name');
    }
    return switch (rest) {
      '/housekeeping/tasks' when query['per_page'] == 1 => apiFixture(
        'agency/housekeeping/tasks_latest',
      ),
      '/housekeeping/tasks' => _tasks(query['status']),
      '/housekeeping/rooms' => apiFixture('agency/housekeeping/rooms'),
      '/housekeeping/stats' => apiFixture('agency/housekeeping/stats'),
      '/properties' => apiFixture('agency/properties'),
      '/units' => apiFixture('agency/planning/units'),
      '/members' => apiFixture('agency/planning/members'),
      '/roles' => apiFixture(roles),
      _ => null,
    };
  }

  Object? _tasks(Object? status) {
    final all = hkObject('tasks');
    return {
      ...all,
      'data': [
        for (final task in hkList('tasks'))
          if (status == null || task['status'] == status) task,
      ],
    };
  }

  Object? _post(String rest) {
    if (rest == '/housekeeping/tasks') {
      return apiFixture('agency/housekeeping/task_created');
    }
    if (rest == '/housekeeping/tasks/auto-assign') {
      return apiFixture('agency/housekeeping/auto_assign');
    }
    final name = _transitions[rest.split('/').last];
    return name == null ? null : apiFixture('agency/housekeeping/$name');
  }
}
