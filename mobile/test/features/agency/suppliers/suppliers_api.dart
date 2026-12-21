import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

const profileId = '01a29878-e0e8-70cf-ba02-8d0cc5b1df16';
const partyId = '01a29878-a70c-735b-b542-1f430b16bad5';
const otherProfileId = '01a29876-e6ba-71d0-bda5-2217f929ae0d';
const otherPartyId = '01a29876-e3c5-71b7-891e-e78f5775ff0a';
const plumbingId = '01a24cd7-e558-737a-95e0-565fa44006b5';
const liabilityTypeId = '01a24cd7-e513-708c-9796-09b482eb582c';

String get orgPrefix => '/org/$agencyOrgId';

Map<String, Object?> _copy(String name) => apiObject('agency/suppliers/$name');

Map<String, Object?> supplierWith(
  String name, {
  String? status,
  bool? preferred,
}) {
  final body = _copy(name);
  final data = body['data']! as Map<String, Object?>;
  if (status != null) data['status'] = status;
  if (preferred != null) data['preferred'] = preferred;
  return body;
}

/// Serveur des écrans prestataires : lectures depuis les fixtures capturées
/// sur le staging, écritures qui répondent comme les vraies Resources.
/// `failures` impose l'erreur de la prochaine écriture dont le chemin finit
/// par la clé.
class SuppliersApi() {
  final Map<String, List<Object?>> failures = {};
  Object? list = apiFixture('agency/suppliers/suppliers');
  Object? detail = apiFixture('agency/suppliers/supplier');
  Object? certificates = apiFixture('agency/suppliers/certificates_mixed');
  Object? interventions = apiFixture('agency/suppliers/interventions_supplier');
  Object? party = apiFixture('agency/suppliers/party');
  Object? interventionDetail = apiFixture(
    'agency/suppliers/intervention_invoiced',
  );
  Object? searchResults = apiFixture('agency/suppliers/parties_search');
  Object? read;
  String roles = 'agency/roles_manager';

  Object? call(RecordedCall call) {
    if (!call.path.startsWith(orgPrefix)) return null;
    final rest = call.path.substring(orgPrefix.length);
    if (call.method != 'GET') {
      final queued = failures['${call.method} $rest'];
      if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
      return _write(call, rest);
    }
    final queued = failures['GET $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return _read(rest, call) ?? agencyApi(call);
  }

  Object? _read(String rest, RecordedCall call) {
    if (rest == '/suppliers') return _filtered(call.query?['status']);
    if (rest == '/suppliers/$profileId') return detail;
    if (rest == '/parties') return searchResults;
    if (rest == '/parties/$partyId') return party;
    if (rest == '/roles') return apiFixture(roles);
    if (rest == '/interventions') return interventions;
    if (rest.startsWith('/interventions/')) return interventionDetail;
    if (rest == '/documents/certificates') return certificates;
    if (rest == '/catalog/vocabularies/intervention_nature/terms') {
      return apiFixture('agency/suppliers/trade_terms');
    }
    if (rest == '/catalog/vocabularies/certificate_type/terms') {
      return apiFixture('agency/suppliers/certificate_types');
    }
    if (rest.isEmpty) return apiFixture('agency/maintenance/organization');
    return null;
  }

  Object? _filtered(Object? status) {
    final body = list;
    if (status == null || body is! Map<String, Object?>) return body;
    return {
      ...body,
      'data': [
        for (final row in body['data']! as List<Object?>)
          if ((row! as Map<String, Object?>)['status'] == status) row,
      ],
    };
  }

  Object? _write(RecordedCall call, String rest) {
    if (rest == '/suppliers') {
      return apiFixture('agency/suppliers/supplier_created');
    }
    if (rest.startsWith('/suppliers/') && call.method == 'PATCH') {
      return apiFixture('agency/suppliers/supplier_updated');
    }
    if (rest.endsWith('/suspend')) {
      return apiFixture('agency/suppliers/supplier_suspended');
    }
    if (rest.endsWith('/activate')) {
      return apiFixture('agency/suppliers/supplier_activated');
    }
    if (rest.endsWith('/archive')) {
      return apiFixture('agency/suppliers/supplier_archived');
    }
    if (rest == '/parties') return apiFixture('agency/suppliers/party_created');
    if (rest == '/documents/files') {
      return apiFixture('agency/suppliers/file_uploaded');
    }
    if (rest == '/documents/certificates') {
      return apiFixture('agency/suppliers/certificate_created');
    }
    if (rest.endsWith('/renew')) {
      return apiFixture('agency/suppliers/certificate_renewed');
    }
    return null;
  }
}

ApiException supplierProblem(String name, {required int status}) =>
    apiProblem('agency/suppliers/$name', status: status);
