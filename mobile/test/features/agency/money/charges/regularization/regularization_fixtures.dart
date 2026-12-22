import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/api_fixtures.dart';
import '../../../../../helpers/fakes.dart';

const propertyId = '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee';
const unitA = '01a1ef81-6000-7000-8000-000000000001';
const unitB = '01a1ef81-6000-7000-8000-000000000002';
const exerciseId = '01a1ef81-7000-7000-8000-000000000001';
const itemId = '01a1ef81-7100-7000-8000-000000000001';
const statementId = '01a1ef81-7200-7000-8000-000000000001';
const failedStatementId = '01a1ef81-7200-7000-8000-000000000002';
const leaseId = '01a1ef81-7300-7000-8000-000000000001';
const keyId = '01a1ef81-7400-7000-8000-000000000001';
const consumptionKeyId = '01a1ef81-7400-7000-8000-000000000002';
const expenseId = '01a1ef81-7500-7000-8000-000000000001';
const fileId = '01a1ef81-7600-7000-8000-000000000001';
const newExerciseId = '01a1ef81-7000-7000-8000-000000000009';
const tenantPartyId = '01a1ef81-7800-7000-8000-000000000001';

String get chargesPath => '/org/$agencyOrgId/charges';
String get exercisePath => '$chargesPath/exercises/$exerciseId';
String get statementPath => '$chargesPath/statements/$statementId';

Map<String, Object?> money(int minor) => {'amount': minor, 'currency': 'EUR'};

Map<String, Object?> exerciseJson({
  String status = 'draft',
  int lockVersion = 3,
  bool computed = false,
  bool issued = false,
  bool acknowledged = false,
  String id = exerciseId,
}) => {
  'id': id,
  'property_id': propertyId,
  'period_start': '2025-01-01',
  'period_end': '2026-01-01',
  'status': status,
  'jurisdiction': 'FR',
  'only_lease_id': null,
  'prescription_acknowledged': acknowledged,
  'computed_at': computed ? '2026-02-01T10:00:00+00:00' : null,
  'issued_at': issued ? '2026-02-10T08:30:00+00:00' : null,
  'lock_version': lockVersion,
};

Map<String, Object?> itemJson({
  String id = itemId,
  String label = 'Eau froide',
  String? key = keyId,
  String? unit,
  List<Map<String, Object?>>? sources,
  List<Map<String, Object?>> consumptions = const [],
}) => {
  'id': id,
  'label': label,
  'rubric': 'water',
  'key_id': unit == null ? key : null,
  'unit_id': unit,
  'position': 1,
  'amount': money(120000),
  'owner_share': money(20000),
  'sources':
      sources ??
      [
        {'kind': 'expense', 'id': expenseId, 'amount': money(120000)},
      ],
  'consumptions': consumptions,
};

Map<String, Object?> statementSummaryJson({
  String id = statementId,
  String status = 'computed',
  int balance = 15000,
  String? number,
  String? settlement,
  String? failureReason,
}) => {
  'id': id,
  'exercise_id': exerciseId,
  'lease_id': leaseId,
  'number': number,
  'status': status,
  'occupied_days': 365,
  'share_total': money(100000),
  'provisions_called': money(85000),
  'provisions_unpaid': money(0),
  'balance': money(balance),
  'suggested_monthly_provision': money(8500),
  'settlement': settlement,
  'not_before': null,
  'mandant_party_id': null,
  'issued_at': status == 'issued' ? '2026-02-10T08:30:00+00:00' : null,
  'supersedes_id': null,
  'failure_reason': failureReason,
  'lock_version': 1,
};

Map<String, Object?> exerciseViewJson({
  String status = 'draft',
  bool withItems = true,
  List<Map<String, Object?>>? statements,
  List<Map<String, Object?>>? items,
  bool computed = false,
  bool issued = false,
  int lockVersion = 3,
  String id = exerciseId,
}) => {
  ...exerciseJson(
    status: status,
    computed: computed,
    issued: issued,
    lockVersion: lockVersion,
    id: id,
  ),
  'items': items ?? (withItems ? [itemJson()] : <Map<String, Object?>>[]),
  'statements': statements ?? <Map<String, Object?>>[],
};

Map<String, Object?> computeJson() => {
  ...exerciseViewJson(
    status: 'computed',
    computed: true,
    statements: [statementSummaryJson()],
  ),
  'excluded_leases': [
    {'lease_id': '01a1ef81-7300-7000-8000-000000000009', 'reason': 'flat_rate'},
  ],
};

Map<String, Object?> statementJson({
  String status = 'issued',
  int balance = 15000,
  String? settlement,
  Map<String, Object?>? plan,
  bool tenantVisible = false,
  String? failureReason,
}) => {
  ...statementSummaryJson(
    status: status,
    balance: balance,
    number: status == 'issued' ? 'DEC-2025-0001' : null,
    settlement: settlement ?? (plan == null ? 'next_installments' : 'plan_12'),
    failureReason: failureReason,
  ),
  'plan': plan,
  'lines': [
    {
      'item_id': itemId,
      'label': 'Eau froide',
      'rubric': 'water',
      'split_label': 'Tantièmes d’eau',
      'item_amount': money(120000),
      'weight': 250,
      'denominator': 1000,
      'days': 365,
      'share': money(30000),
    },
  ],
  'files': [
    {
      'id': fileId,
      'label': 'Facture d’eau 2025',
      'tenant_visible': tenantVisible,
      'visible_until': null,
    },
  ],
};

Map<String, Object?> keyJson({
  String id = keyId,
  String kind = 'tantiemes',
  bool archived = false,
  String label = 'Tantièmes d’eau',
}) => {
  'id': id,
  'property_id': propertyId,
  'label': label,
  'kind': kind,
  'archived': archived,
  'lock_version': 1,
  'versions': [
    {
      'id': '01a1ef81-7410-7000-8000-000000000001',
      'valid_from': '2024-01-01',
      'valid_to': null,
      'shares': kind == 'tantiemes' || kind == 'custom'
          ? [
              {'unit_id': unitA, 'weight': 600},
              {'unit_id': unitB, 'weight': 400},
            ]
          : <Map<String, Object?>>[],
    },
  ],
};

Map<String, Object?> expenseJson({
  String id = expenseId,
  int recoverable = 120000,
}) => {
  'id': id,
  'property_id': propertyId,
  'unit_id': null,
  'kind': 'payment',
  'category_term_id': '01a1ef81-7700-7000-8000-000000000001',
  'payee_party_id': null,
  'payee_label': 'Veolia Eau',
  'reference': 'F-2025-118',
  'document_on': '2025-06-15',
  'service_from': '2025-06-01',
  'service_to': '2025-07-01',
  'total_gross': money(150000),
  'tax_amount': money(0),
  'recoverable_amount': money(recoverable),
  'recoverable_rubric': 'water',
  'settlement': 'bank',
  'paid_on': '2025-06-20',
  'mandate_id': null,
  'mandant_party_id': null,
  'status': 'recorded',
  'cancel_reason': null,
  'posted': true,
  'files': <String>[],
  'lock_version': 1,
  'created_at': '2025-06-16T09:00:00+00:00',
};

Map<String, Object?> overviewRowJson({
  String id = statementId,
  String state = 'sent',
  int balance = 15000,
  String status = 'issued',
}) => {
  'id': id,
  'exercise_id': exerciseId,
  'number': status == 'issued' ? 'DEC-2025-0001' : null,
  'lease': {'id': leaseId, 'reference': 'BAIL-0012'},
  'tenant': {
    'id': '01a1ef81-7800-7000-8000-000000000001',
    'name': 'Camille Hernandez',
  },
  'unit': {'id': unitA, 'reference': 'Apt 3B'},
  'property': {'id': propertyId, 'name': 'Résidence Roy'},
  'mandant': null,
  'period': {'start': '2025-01-01', 'end': '2026-01-01'},
  'provisions': money(85000),
  'actual': money(100000),
  'balance': money(balance),
  'state': state,
  'status': status,
  'settlement': 'next_installments',
  'lock_version': 1,
};

Map<String, Object?> overviewJson({
  List<Map<String, Object?>>? rows,
  int page = 1,
  int lastPage = 1,
  int total = 1,
}) => {
  'data': rows ?? [overviewRowJson()],
  'links': {'first': null, 'last': null, 'prev': null, 'next': null},
  'meta': {
    'page': page,
    'per_page': 50,
    'total': total,
    'last_page': lastPage,
    'as_of': '2026-12-21',
    'year': 2025,
    'years': [2025, 2024],
    'tabs': {'all': 1, 'draft': 0, 'sent': 1, 'settled': 0},
    'kpis': {
      'statements': {'count': 1, 'sent': 1, 'settled': 0},
      'to_claim': {'amount': money(15000), 'count': 1},
      'to_refund': {'amount': money(0), 'count': 0},
      'drafts': {'count': 0, 'units': <String>[]},
    },
    'choices': {
      'properties': [
        {'id': propertyId, 'label': 'Résidence Roy'},
      ],
      'mandants': <Map<String, Object?>>[],
    },
  },
};

Map<String, Object?> partyJson({
  String id = tenantPartyId,
  String name = 'Camille Hernandez',
  String? email = 'camille@example.test',
}) => {
  'id': id,
  'kind': 'person',
  'display_name': name,
  'primary_email': email,
  'primary_phone': null,
  'is_anonymized': false,
  'archived_at': null,
};

Map<String, Object?> tenancyJson({
  List<Map<String, Object?>>? leases,
  String partyId = tenantPartyId,
}) => {
  'party': {
    'id': partyId,
    'display_name': 'Camille Hernandez',
    'kind': 'person',
    'is_anonymized': false,
  },
  'leases':
      leases ??
      [
        {
          'id': leaseId,
          'reference': 'BAIL-0012',
          'role': 'tenant',
          'phase': 'active',
          'main_unit': {
            'id': unitA,
            'reference': 'Apt 3B',
            'property': {'id': propertyId, 'name': 'Résidence Roy'},
          },
          'since': '2024-01-01',
          'end_date': null,
        },
      ],
};

Map<String, Object?> pageOf(List<Object?> data) => {
  'data': data,
  'links': {'first': null, 'last': null, 'prev': null, 'next': null},
  'meta': {
    'path': 'x',
    'per_page': 100,
    'next_cursor': null,
    'prev_cursor': null,
  },
};

ApiException refusal(
  int status,
  String code,
  String message, {
  Map<String, List<String>> fieldErrors = const {},
}) => ApiException(
  statusCode: status,
  message: message,
  code: code,
  fieldErrors: fieldErrors,
);

/// Réponses du serveur de charges : lectures depuis l'état courant, écritures
/// qui le font évoluer ; `script` impose la réponse suivante d'une route
/// (`METHODE /chemin`, relatif à l'organisation), consommée dans l'ordre.
class ChargesApi() {
  String roles = 'agency/roles_manager';
  Object? exerciseView = exerciseViewJson();
  Object? exerciseList = pageOf([exerciseJson()]);
  Object? statement = statementJson();
  Object? overview = overviewJson();
  Object? keys = {
    'data': [keyJson(), keyJson(id: consumptionKeyId, kind: 'consumption')],
  };
  Object? expenses = pageOf([expenseJson()]);
  Object? parties = pageOf([partyJson()]);
  Object? tenancies = {
    'data': [tenancyJson()],
  };
  final Map<String, List<Object?>> script = {};

  static final units = pageOf([
    {'id': unitA, 'reference': 'Apt 3B', 'surface_hundredths': 6500},
    {'id': unitB, 'reference': 'Apt 4A', 'surface_hundredths': 4300},
  ]);

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    return switch (call.method) {
      'GET' => _read(call, rest),
      'DOWNLOAD' => _download(rest),
      _ => _write(call.method, rest),
    };
  }

  Object? _download(String rest) => Uint8List.fromList(
    (rest.contains('.csv')
            ? 'locataire;solde\nCamille;150,00'
            : '%PDF-1.4 test')
        .codeUnits,
  );

  Object? _read(RecordedCall call, String rest) {
    if (rest.isEmpty) {
      return {
        'data': {'id': agencyOrgId, 'currency': 'EUR', 'kind': 'agency'},
      };
    }
    return switch (rest) {
      '/roles' => apiFixture(roles),
      '/properties' => apiFixture('agency/properties'),
      '/units' => units,
      '/catalog/vocabularies/expense_category/terms' => {
        'data': [
          {
            'id': '01a1ef81-7700-7000-8000-000000000001',
            'key': 'water_supply',
            'labels': {'fr': 'Eau'},
            'metadata': {'recoverable_by_default': true},
            'archived': false,
            'hidden': false,
          },
        ],
      },
      '/catalog/vocabularies/charge_rubric/terms' => {
        'data': [
          {
            'id': '01a1ef81-7900-7000-8000-000000000001',
            'key': 'water',
            'labels': {'fr': 'Eau'},
            'metadata': {'recoverable_by_default': true},
            'archived': false,
            'hidden': false,
          },
          {
            'id': '01a1ef81-7900-7000-8000-000000000002',
            'key': 'heating',
            'labels': {'fr': 'Chauffage'},
            'metadata': {'recoverable_by_default': true},
            'archived': false,
            'hidden': false,
          },
        ],
      },
      '/parties' => parties,
      '/leases/tenancies' => tenancies,
      '/charges/exercises' => exerciseList,
      '/charges/exercises/$exerciseId' => {'data': exerciseView},
      '/charges/exercises/$newExerciseId' => {
        'data': exerciseViewJson(id: newExerciseId),
      },
      '/charges/expenses' => expenses,
      '/charges/statements/overview' => overview,
      '/charges/statements/$statementId' => {'data': statement},
      '/charges/properties/$propertyId/charge-keys' => keys,
      _ => null,
    };
  }

  Object? _write(String method, String rest) {
    if (rest == '/charges/exercises') {
      return {'data': exerciseViewJson(id: newExerciseId, withItems: false)};
    }
    if (rest.endsWith('/compute')) {
      exerciseView = exerciseViewJson(
        status: 'computed',
        computed: true,
        statements: [statementSummaryJson()],
      );
      return {'data': computeJson()};
    }
    if (rest.endsWith('/issue')) {
      exerciseView = exerciseViewJson(
        status: 'issued',
        computed: true,
        issued: true,
        statements: [statementSummaryJson(status: 'issued')],
      );
      return {'data': exerciseView};
    }
    if (rest.endsWith('/discard')) {
      return {'data': exerciseJson(status: 'discarded')};
    }
    if (rest.endsWith('/rectify')) {
      return {'data': exerciseViewJson(id: newExerciseId)};
    }
    if (rest.endsWith('/installment-plan')) {
      statement = statementJson(
        plan: {
          'id': '01a1ef81-7a00-7000-8000-000000000001',
          'reason': 'Accord écrit',
          'recorded_at': '2026-03-01T09:00:00+00:00',
        },
      );
      return {'data': statement};
    }
    if (rest.contains('/files/')) {
      statement = statementJson(tenantVisible: true);
      return {'data': statement};
    }
    if (rest.endsWith('/retry')) return {'data': statementJson()};
    if (rest.endsWith('/archive')) {
      return {'data': keyJson(archived: true)};
    }
    if (rest.endsWith('/versions') || rest.endsWith('/charge-keys')) {
      return {'data': keyJson()};
    }
    if (method == 'PATCH') return {'data': exerciseView};
    return null;
  }
}
