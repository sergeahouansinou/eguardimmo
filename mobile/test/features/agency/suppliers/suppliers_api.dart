import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

const supplierId = '01a29ea1-58c4-7292-b74e-e06cf437f583';
const supplierPartyId = '01a29ea1-58a5-721d-9e1b-62b649a5d454';
const electricianId = '01a29ea1-58d2-73e7-acc7-5fce6d2834ec';
const activeContractId = '01a29ea1-58e2-72a9-81c8-a0f166abf222';
const draftContractId = '01a29ea1-58dd-724e-9bb7-5ee2d1f8aa51';
const plumbingId = '01a24cd7-e558-737a-95e0-565fa44006b5';
const propertyId = '01a29ea1-589b-717f-b2f0-59436bbe63f8';

String get orgPrefix => '/org/$agencyOrgId';

Map<String, Object?> supplierWith(String name, {String? status}) {
  final body = apiObject('agency/suppliers/$name');
  final data = body['data']! as Map<String, Object?>;
  if (status != null) data['status'] = status;
  return body;
}

Map<String, Object?> emptyList(String name) {
  final body = apiObject('agency/$name');
  body['data'] = <Object?>[];
  return body;
}

/// Serveur des écrans fournisseurs et contrats : lectures depuis les
/// fixtures capturées sur les Resources du backend. `script` impose la
/// réponse suivante d'une route (`METHODE /chemin`), consommée dans l'ordre.
class SuppliersApi() {
  final Map<String, List<Object?>> script = {};
  Object? suppliers = apiFixture('agency/suppliers/suppliers');
  Object? contracts = apiFixture('agency/contracts/contracts_list');
  Object? supplierDetail = apiFixture('agency/suppliers/supplier');
  Object? contractDetail = apiFixture(
    'agency/contracts/contract_detail_active',
  );
  Object? interventions = apiFixture('agency/suppliers/interventions_supplier');
  String roles = 'agency/roles_manager';

  Object? call(RecordedCall call) {
    if (!call.path.startsWith(orgPrefix)) return null;
    final rest = call.path.substring(orgPrefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return switch (call.method) {
      'GET' => _read(call, rest),
      'DELETE' => const <String, Object?>{},
      _ => _write(call, rest),
    };
  }

  Object? _read(RecordedCall call, String rest) {
    if (rest == '/suppliers') return suppliers;
    if (rest == '/suppliers/$supplierId') return supplierDetail;
    if (rest == '/supplier-contracts') return _contractsFor(call);
    if (rest == '/supplier-contracts/$activeContractId') return contractDetail;
    if (rest == '/supplier-contracts/$draftContractId') {
      return apiFixture('agency/contracts/contract_detail_draft');
    }
    return switch (rest) {
      '/parties' => apiFixture('agency/suppliers/parties_search'),
      '/interventions' => interventions,
      '/roles' => apiFixture(roles),
      '/properties' => apiFixture('agency/contracts/properties'),
      '/catalog/vocabularies/intervention_nature/terms' => apiFixture(
        'agency/suppliers/trade_terms',
      ),
      '' => apiFixture('agency/maintenance/organization'),
      _ when rest.startsWith('/parties/') => apiFixture(
        'agency/suppliers/party',
      ),
      _ when rest.startsWith('/interventions/') => apiFixture(
        'agency/suppliers/intervention_invoiced',
      ),
      _ => agencyApi(call),
    };
  }

  Object? _contractsFor(RecordedCall call) {
    final body = contracts;
    final owner = call.query?['supplier_id'];
    if (owner == null || body is! Map<String, Object?>) return body;
    return {
      ...body,
      'data': [
        for (final row in body['data']! as List<Object?>)
          if (((row! as Map<String, Object?>)['supplier']!
                  as Map<String, Object?>)['id'] ==
              owner)
            row,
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
    if (rest.endsWith('/activate') && rest.startsWith('/suppliers/')) {
      return apiFixture('agency/suppliers/supplier_activated');
    }
    if (rest.endsWith('/archive')) {
      return apiFixture('agency/suppliers/supplier_archived');
    }
    if (rest == '/supplier-contracts') {
      return apiFixture('agency/contracts/contract_draft_created');
    }
    if (rest.endsWith('/activate')) {
      return apiFixture('agency/contracts/contract_activated');
    }
    if (rest.endsWith('/terminate')) {
      return apiFixture('agency/contracts/contract_terminated');
    }
    if (rest.endsWith('/document')) {
      return apiFixture('agency/contracts/contract_document_attached');
    }
    if (call.method == 'PATCH' && rest.startsWith('/supplier-contracts/')) {
      return apiFixture('agency/contracts/contract_detail_active');
    }
    return null;
  }
}
