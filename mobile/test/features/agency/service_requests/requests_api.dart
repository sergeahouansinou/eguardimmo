import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'requests_fixtures.dart';

const _detailById = {
  reportedId: 'detail_reported',
  qualifiedId: 'detail_qualified',
  declinedId: 'detail_declined',
  cancelledId: 'detail_cancelled',
  inProgressId: 'detail_in_progress',
  completedId: 'detail_completed',
  createdId: 'detail_reported',
};

/// Serveur des demandes de service : lectures depuis les fixtures capturées
/// sur les Resources du backend. `script` impose la réponse suivante d'une
/// route (`METHODE /chemin`, ou `METHODE /chemin?cle=valeur`), consommée dans
/// l'ordre.
class RequestsApi() {
  final Map<String, List<Object?>> script = {};
  String roles = 'agency/roles_manager';
  String list = 'list';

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
      'GET' => _read(rest),
      'POST' when rest == '/interventions' => apiFixture(
        'agency/service_requests/created',
      ),
      'POST' when rest.endsWith('/qualify') => apiFixture(
        'agency/service_requests/qualify_response',
      ),
      'POST' when rest.endsWith('/decline') => apiFixture(
        'agency/service_requests/decline_response',
      ),
      'POST' when rest.endsWith('/cancel') => apiFixture(
        'agency/service_requests/cancel_response',
      ),
      'POST' when rest.endsWith('/comments') => apiFixture(
        'agency/service_requests/comment_response',
      ),
      _ => null,
    };
  }

  Object? _read(String rest) {
    if (rest.startsWith('/interventions/') &&
        rest != '/interventions/context') {
      final name = _detailById[rest.substring('/interventions/'.length)];
      return name == null ? null : apiFixture('agency/service_requests/$name');
    }
    return switch (rest) {
      '/interventions' => apiFixture('agency/service_requests/$list'),
      '/interventions/context' => apiFixture('agency/service_requests/context'),
      '/catalog/vocabularies/intervention_nature/terms' => apiFixture(
        'agency/service_requests/natures',
      ),
      '/units' => apiFixture('agency/service_requests/units'),
      '/members' => apiFixture('agency/planning/members'),
      '/roles' => apiFixture(roles),
      _ => null,
    };
  }
}
