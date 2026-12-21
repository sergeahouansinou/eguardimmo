import '../../../../helpers/agency_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const registersFixtures = 'agency/reports/registers';

String get registersBase => '/org/$agencyOrgId/reporting';

Object? registersFixture(String name) => apiFixture('$registersFixtures/$name');

Map<String, Object?> registersObject(String name) =>
    apiObject('$registersFixtures/$name');

/// Réponses du serveur pour les quatre registres ; `answers` remplace la
/// réponse d'un chemin (objet JSON ou ApiException).
FakeHandler registersApi([Map<String, Object?> answers = const {}]) => (call) {
  if (call.method != 'GET' || !call.path.startsWith(registersBase)) {
    return null;
  }
  final route = call.path.substring(registersBase.length);
  if (answers.containsKey(route)) return answers[route];
  return switch (route) {
    '/contacts' => registersFixture('contacts'),
    '/insurances' => registersFixture('insurances'),
    '/insurances/summary' => registersFixture('insurance_summary'),
    '/notices' => registersFixture('notices'),
    '/documents' => registersFixture('documents'),
    _ => null,
  };
};

Map<String, Object?> withMeta(
  Map<String, Object?> page, {
  required int number,
  required int last,
  required int total,
}) {
  final meta = {...page['meta']! as Map<String, Object?>};
  meta['page'] = number;
  meta['last_page'] = last;
  meta['total'] = total;
  return {...page, 'meta': meta};
}
