import 'agency_api.dart';
import 'api_fixtures.dart';
import 'fakes.dart';

const natureId = '01a24cd7-e558-737a-95e0-565fa44006b5';
const unitId = '01a24d16-88eb-73a3-a01e-8c727acc2c23';
const supplierPartyId = '01a1ef81-5300-7000-8000-0000000000a1';
const maintenanceQuoteId = '01a29877-64d1-739f-8887-ad51450e1d28';

Map<String, Object?> interventionResponse(
  String status, {
  Object? supplier,
  int lock = 1,
}) {
  final body = apiObject('agency/intervention_reported');
  final data = body['data']! as Map<String, Object?>;
  data['status'] = status;
  data['supplier'] = supplier;
  data['lock_version'] = lock;
  return body;
}

/// Serveur de l'espace maintenance : lectures depuis les fixtures capturées,
/// écritures qui font avancer le statut de l'intervention comme le vrai
/// serveur. `failures` impose une erreur à la prochaine écriture d'une route.
class MaintenanceApi() {
  final List<({String route, Object error})> failures = [];
  String status = 'reported';
  Object? supplier;
  int lock = 1;

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    if (call.method == 'POST') return _write(call, rest);
    if (call.method != 'GET') return null;
    if (rest.startsWith('/interventions/') &&
        rest != '/interventions/context') {
      return interventionResponse(status, supplier: supplier, lock: lock);
    }
    if (rest.endsWith('/submission')) {
      return apiFixture('agency/maintenance/submission');
    }
    if (rest.isEmpty) return apiFixture('agency/maintenance/organization');
    return switch (rest) {
      '/catalog/vocabularies/intervention_nature/terms' => apiFixture(
        'agency/maintenance/natures',
      ),
      '/interventions/context' => apiFixture('agency/maintenance/context'),
      '/quotes' => apiFixture('agency/maintenance/quotes'),
      '/suppliers' => apiFixture('agency/maintenance/suppliers_active'),
      '/units' => apiFixture('agency/maintenance/units'),
      _ => agencyApi(call),
    };
  }

  Object? _write(RecordedCall call, String rest) {
    if (failures.isNotEmpty && rest.endsWith(failures.first.route)) {
      return failures.removeAt(0).error;
    }
    if (rest.endsWith('/submit')) {
      return apiFixture('agency/maintenance/submission');
    }
    if (rest.endsWith('/qualify')) status = 'qualified';
    if (rest.endsWith('/assign')) {
      status = 'quoting';
      supplier = {'id': supplierPartyId, 'name': 'Plomberie Sow'};
    }
    if (rest.endsWith('/engage')) status = 'approved';
    lock++;
    return interventionResponse(status, supplier: supplier, lock: lock);
  }
}
