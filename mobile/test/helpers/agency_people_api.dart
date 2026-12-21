import 'agency_api.dart';
import 'api_fixtures.dart';
import 'fakes.dart';

const tenantId = '01a24d16-88d1-729b-9006-87f05f2ef6a3';
const tenantLeaseId = '01a24d16-88da-72a2-89dd-24d63e1a7378';
const recoveryCaseId = '01a2987f-a53a-72d4-9962-e1735b70e448';
const recoveryBundleId = '01a2987f-c814-722f-8cc7-449d3b48e85f';
const bailiffTermId = '01a24cd7-e4cf-7274-9023-60088321a72e';
const bailiffId = '01a29880-d679-7375-bad5-f6e85121f287';
const peopleInstallmentId = '01a24d18-ded6-715b-955f-c2066e226b42';

Object? _people(String name) => apiFixture('agency/people/$name');

/// Réponses du serveur pour les écrans locataires et recouvrement : lectures
/// depuis les fixtures capturées sur le staging, écritures répondant comme les
/// vraies Resources. `script` impose la réponse suivante d'une route
/// (`METHODE /chemin`), consommée dans l'ordre.
class PeopleApi() {
  Object? caseDetail;
  Object? casesList = _people('cases_empty');
  Object? debts = _people('debts_current');
  Object? bundle = _people('bundle_transmitted');
  String roles = 'agency/roles_manager';
  final Map<String, List<Object?>> script = {};

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return call.method == 'GET' ? _read(rest, call.query) : _write(rest, call);
  }

  Object? _read(String rest, Map<String, Object?>? query) {
    if (rest == '/roles') return apiFixture(roles);
    if (rest == '/parties') {
      final category = query?['category'];
      if (category == null) return _people('parties');
      return category == bailiffTermId
          ? _people('bailiffs')
          : _people('category_empty');
    }
    return switch (rest) {
      '' => _people('org'),
      '/parties/$tenantId' => _people('party'),
      '/parties/$tenantId/tenant-access' => _people('access'),
      '/leases/tenancies' => _people('tenancies'),
      '/leases/$tenantLeaseId' => _people('lease'),
      '/catalog/vocabularies/contact_category/terms' => _people('terms'),
      '/rent/leases/$tenantLeaseId/balance' => _people('balance'),
      '/rent/installments' => _people('installments'),
      '/rent/payments' => _people('payments'),
      '/recovery/unpaid' => _people('unpaid_camille'),
      '/recovery/debts' => debts,
      '/recovery/debtors' => _people('debtors'),
      '/recovery/debtors/$tenantId/account' => _people('account'),
      '/recovery/aged-balance' => _people('aged'),
      '/recovery/cases' => casesList,
      '/recovery/cases/$recoveryCaseId' => caseDetail ?? _people('case_open'),
      '/recovery/cases/$recoveryCaseId/acts' => _people('acts'),
      '/recovery/bundles/$recoveryBundleId' => bundle,
      _ => agencyApi(RecordedCall('GET', '/org/$agencyOrgId$rest')),
    };
  }

  Object? _write(String rest, RecordedCall call) => switch (rest) {
    '/recovery/cases' => _people('case_opened'),
    '/recovery/reminders' => _people('reminders_sent'),
    '/parties' =>
      (call.body! as Map<String, Object?>)['kind'] == 'company'
          ? _people('bailiff_created')
          : _people('party'),
    _ when rest.endsWith('/acts') => _people('act_created'),
    _ when rest.endsWith('/status') => _people('case_in_plan'),
    _ when rest.endsWith('/bundles') => _people('bundle_created'),
    _ when rest.endsWith('/transmissions') => _people('transmission_created'),
    _ => null,
  };
}
