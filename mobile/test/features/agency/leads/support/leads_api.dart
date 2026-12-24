import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const appLeadId = '01a1ef81-8a00-7000-8000-0000000000c1';
const manualLeadId = '01a1ef81-8a00-7000-8000-0000000000c2';
const walkInLeadId = '01a1ef81-8a00-7000-8000-0000000000c3';
const publishedListingId = '01a1ef81-6a00-7000-8000-0000000000a1';
const draftListingId = '01a1ef81-6a00-7000-8000-0000000000a2';

Object? leadsFixture(String name) => apiFixture('agency/leads/$name');

ApiException leadsProblem(String name, int status) =>
    apiProblem('agency/leads/$name', status: status);

/// Serveur simulé des leads : lectures par fixtures, écritures enregistrées
/// dans [writes]. `script` impose la réponse suivante d'une route
/// (`METHODE /chemin`), consommée dans l'ordre.
class LeadsApi() {
  Object? list = leadsFixture('list');
  Object? detail = leadsFixture('detail_app');
  Object? answered = leadsFixture('answered');
  Object? reopened = leadsFixture('reopened');
  Object? created = leadsFixture('created');
  Object? overview = apiFixture('agency/visits/listings_overview');
  Object? overviewNext = apiFixture('agency/visits/listings_overview_page2');
  String roles = 'agency/roles_manager';
  String leadId = appLeadId;
  final Map<String, List<Object?>> script = {};
  final List<RecordedCall> writes = [];
  final List<RecordedCall> reads = [];

  List<RecordedCall> writesTo(String suffix) => [
    for (final call in writes)
      if (call.path.endsWith(suffix)) call,
  ];

  Map<String, Object?> bodyOf(RecordedCall call) =>
      call.body! as Map<String, Object?>;

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final isWrite = call.method != 'GET';
    (isWrite ? writes : reads).add(call);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return switch (call.method) {
      'GET' => _read(rest, call.query ?? const {}),
      'POST' when rest == '/listings/leads' => created,
      'POST' when rest.endsWith('/answer') => answered,
      'POST' when rest.endsWith('/reopen') => reopened,
      _ => null,
    };
  }

  Object? _read(String rest, Map<String, Object?> query) {
    if (rest == '/listings/leads') return list;
    if (rest == '/listings/leads/$leadId') return detail;
    if (rest == '/listings/overview') {
      return query['page'] == 1 ? overview : overviewNext;
    }
    return switch (rest) {
      '' => apiFixture('agency/visits/organization'),
      '/roles' => apiFixture(roles),
      _ => agencyApi(RecordedCall('GET', _path(rest))),
    };
  }

  String _path(String rest) => '/org/$agencyOrgId$rest';
}
