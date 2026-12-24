import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'incidents_fixtures.dart';

String get incidentsPath => '/org/$agencyOrgId/incidents';

const _detailById = {
  pendingIncidentId: 'detail_pending',
  resolvedIncidentId: 'detail_resolved',
  createdIncidentId: 'detail',
};

/// Serveur des incidents : lectures depuis les fixtures capturées sur les
/// Resources du backend. `script` impose la réponse suivante d'une route
/// (`METHODE /chemin`, ou `METHODE /chemin?cle=valeur`), consommée dans l'ordre.
class IncidentsApi() {
  final Map<String, List<Object?>> script = {};
  String roles = 'agency/roles_manager';
  String elements = 'elements';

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
      'POST' when rest == '/incidents' => apiFixture(
        'agency/incidents/created',
      ),
      'POST' when rest.endsWith('/tasks') => apiFixture(
        'agency/incidents/task_created',
      ),
      'PATCH' => apiFixture('agency/incidents/status_changed'),
      'DELETE' => const <String, Object?>{},
      _ => null,
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    if (rest.startsWith('/incidents/') && rest != '/incidents/elements') {
      final name = _detailById[rest.substring('/incidents/'.length)];
      return name == null
          ? apiProblem('agency/incidents/problem_not_found', status: 404)
          : apiFixture('agency/incidents/$name');
    }
    return switch (rest) {
      '/incidents' when query['per_page'] == 1 => apiFixture(
        'agency/incidents/list_latest',
      ),
      '/incidents' => apiFixture('agency/incidents/list'),
      '/incidents/elements' => apiFixture('agency/incidents/$elements'),
      '/members' => apiFixture('agency/planning/members'),
      '/roles' => apiFixture(roles),
      _ => null,
    };
  }
}
