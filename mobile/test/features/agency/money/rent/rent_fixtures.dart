import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';

const leaseId = '01a24d16-88da-72a2-89dd-24d63e1a7378';
const installmentId = '01a24d18-ded6-715b-955f-c2066e226b42';
const paymentId = '01a24d23-dd86-717b-b246-f01ed0f14963';
const receiptId = '01a24d23-dd87-7000-8000-000000000001';
const noticeId = '01a24d23-dad5-70d9-b8b5-fc473248843a';
const _tenantId = '01a24d16-88d1-729b-9006-87f05f2ef6a3';
const _unitId = '01a24d16-88eb-73a3-a01e-8c727acc2c23';
const _propertyId = '01a24d16-88e2-70c7-8822-c3660b07f14c';

Map<String, Object?> money(int amount, [String currency = 'EUR']) => {
  'amount': amount,
  'currency': currency,
};

Map<String, Object?> page(List<Object?> data, {String? next}) => {
  'data': data,
  'links': {'first': null, 'last': null, 'prev': null, 'next': null},
  'meta': {
    'path': 'https://api-stagging.eguardimmo.com/api/v1/x',
    'per_page': 100,
    'next_cursor': next,
    'prev_cursor': null,
  },
};

Map<String, Object?> leaseSummary() => {
  'id': leaseId,
  'reference': 'BL-2026-71891',
  'jurisdiction': 'FR',
  'regime_key': 'fr.residential.unfurnished',
  'status': 'signed',
  'phase': 'running',
  'starts_on': '2026-01-01',
  'end_date': '2028-12-31',
  'duration_months': 36,
  'tacit_renewal': true,
  'periodicity': 'monthly',
  'currency': 'EUR',
  'main_unit': {
    'id': _unitId,
    'reference': 'LOT-49335',
    'property': {'id': _propertyId, 'name': 'Résidence Le Roux'},
  },
  'tenants': [
    {
      'id': _tenantId,
      'display_name': 'Camille Hernandez',
      'kind': 'person',
      'is_anonymized': false,
    },
  ],
  'lock_version': 1,
  'archived_at': null,
};

Map<String, Object?> leaseDetailJson() => {
  ...leaseSummary(),
  'billing_timing': 'advance',
  'due_day': 5,
  'payment_method': null,
  'signed_on': '2025-12-15',
  'signed_file_id': null,
  'notice': null,
  'jurisdiction_data': <String, Object?>{},
  'custom_fields': <String, Object?>{},
  'note': null,
  'units': <Object?>[],
  'parties': <Object?>[],
  'terms': [
    _term('rent', 'Loyer', 65000),
    _term('charges_provision', 'Provision pour charges', 8000),
    {..._term('rent', 'Loyer', 60000), 'in_force': false},
  ],
};

Map<String, Object?> _term(String key, String label, int amount) => {
  'id': '01a24d16-88f0-7000-8000-00000000000a',
  'component': {
    'id': '01a24d16-88f1-7000-8000-00000000000b',
    'key': key,
    'label': label,
    'semantic_key': key,
  },
  'amount': money(amount),
  'vat_bp': 0,
  'indexed': false,
  'valid_from': '2026-01-01',
  'end_date': null,
  'in_force': true,
  'reason': 'initial',
  'replaces_id': null,
};

Map<String, Object?> onlinePaymentsJson({String status = 'succeeded'}) => {
  'data': [
    {
      'id': '01a24d23-dd90-7000-8000-000000000001',
      'created_at': '2026-12-18T09:30:00+00:00',
      'confirmed_at': status == 'succeeded'
          ? '2026-12-18T09:31:00+00:00'
          : null,
      'lease': {'id': leaseId, 'reference': 'BL-2026-71891'},
      'tenant': {'id': _tenantId, 'name': 'Camille Hernandez'},
      'unit': {
        'id': _unitId,
        'reference': 'LOT-49335',
        'property_id': _propertyId,
        'property_name': 'Résidence Le Roux',
      },
      'method': 'card',
      'amount': money(65000),
      'fees': null,
      'provider_fee': null,
      'application_fee': null,
      'net': null,
      'status': status,
      'state': status == 'succeeded' ? 'paid' : 'failed',
      'failure_code': status == 'failed' ? 'card_declined' : null,
    },
  ],
  'meta': {
    'page': 1,
    'per_page': 100,
    'total': 1,
    'last_page': 1,
    'tabs': {'all': 1, 'paid': 1, 'processing': 0, 'failed': 0},
  },
};

Map<String, Object?> installmentJson({
  String status = 'partially_paid',
  bool overdue = true,
  int outstanding = 35000,
  bool withLines = false,
  Map<String, Object?>? receipt,
  String receiptState = 'not_due',
  bool withNotice = true,
  String? cancelledOn,
}) => {
  'id': installmentId,
  'lease': {'id': leaseId, 'reference': 'BL-2026-71891'},
  'party_id': _tenantId,
  'unit_id': _unitId,
  'period': {'start': '2026-12-01', 'end': '2026-12-31'},
  'due_date': '2026-12-05',
  'status': status,
  'is_overdue': overdue,
  'amounts': {
    'rent': money(65000),
    'charges': money(0),
    'vat': money(0),
    'total': money(65000),
  },
  'outstanding': money(outstanding),
  'issued_on': status == 'upcoming' ? null : '2026-12-06',
  'cancelled_on': cancelledOn,
  'cancellation_reason': cancelledOn == null ? null : 'Bail résilié',
  'notice': withNotice && status != 'upcoming'
      ? {
          'id': noticeId,
          'number': 'AV-2026-0001',
          'issued_on': '2026-12-06',
          'fingerprint': 'bfb77f9248c79f826f7b014cf2513d4128217125c2f084e517687455d4043599',
        }
      : null,
  'receipt': receipt,
  'receipt_state': receiptState,
  if (withLines)
    'lines': [
      {
        'id': '01a24d18-ded9-7333-9535-1b88ee1c7698',
        'label': 'Loyer de décembre 2026',
        'component_key': 'rent',
        'semantic': 'rent',
        'from': '2026-12-01',
        'to': '2026-12-31',
        'days': 31,
        'month_days': 31,
        'monthly_amount': money(65000),
        'amount': money(65000),
        'vat_bp': 0,
        'vat_amount': money(0),
      },
    ],
};

Map<String, Object?> paymentJson({
  String status = 'recorded',
  Map<String, Object?>? receipts,
  bool replayed = false,
  bool withAllocations = true,
}) => {
  'id': paymentId,
  'lease_id': leaseId,
  'party_id': _tenantId,
  'status': status,
  'method': 'transfer',
  'amount': money(30000),
  'received_on': '2026-12-04',
  'reference': 'VIR-TEST-1',
  'note': 'Acompte de test',
  'cancelled_on': status == 'cancelled' ? '2026-12-10' : null,
  'cancellation_reason': status == 'cancelled' ? 'Erreur de saisie' : null,
  'recorded_at': '2026-12-06T20:55:25+00:00',
  'allocations': withAllocations
      ? [
          {'installment_id': installmentId, 'amount': money(30000)},
        ]
      : [],
  'advance': money(0),
  'replayed': replayed,
  'receipts': receipts,
};

Map<String, Object?> receiptJson({bool isVoid = false}) => {
  'id': receiptId,
  'number': 'QT-2026-0001',
  'lease': {'id': leaseId, 'reference': 'BL-2026-71891'},
  'installment_id': installmentId,
  'tenants': ['Camille Hernandez'],
  'unit': {
    'id': _unitId,
    'reference': 'LOT-49335',
    'property_name': 'Résidence Le Roux',
    'address': {'city': 'Marseille'},
  },
  'period': {
    'start': '2026-12-01',
    'end': '2026-12-31',
    'due_date': '2026-12-05',
  },
  'amounts': {
    'rent': money(65000),
    'charges': money(0),
    'vat': money(0),
    'total': money(65000),
  },
  'issued_on': '2026-12-21',
  'fingerprint': 'abc',
  'is_void': isVoid,
  'voided_at': isVoid ? '2026-12-22T08:00:00+00:00' : null,
  'void_reason': isVoid ? 'Paiement annulé' : null,
  'snapshot': null,
};

Map<String, Object?> overviewJson({
  int tenants = 1,
  List<Map<String, Object?>>? rows,
  int lastPage = 1,
  int dueToCall = 0,
}) => {
  'data':
      rows ??
      [
        {
          'id': installmentId,
          'lease': {'id': leaseId, 'reference': 'BL-2026-71891'},
          'unit': {
            'id': _unitId,
            'reference': 'LOT-49335',
            'property_id': _propertyId,
            'property_name': 'Résidence Le Roux',
            'address': {'city': 'Marseille'},
          },
          'tenant': {'id': _tenantId, 'name': 'Camille Hernandez'},
          'mandant': null,
          'letting_kind': 'unfurnished',
          'period': {'start': '2026-12-01', 'end': '2026-12-31'},
          'due_date': '2026-12-05',
          'status': 'partially_paid',
          'is_overdue': true,
          'amounts': {
            'total': money(65000),
            'collected': money(30000),
            'outstanding': money(35000),
          },
          'notice': {'number': 'AV-2026-0001', 'issued_on': '2026-12-06'},
          'receipt': null,
          'receipt_state': 'not_due',
        },
      ],
  'meta': {
    'page': 1,
    'per_page': 100,
    'total': tenants,
    'last_page': lastPage,
    'as_of': '2026-12-21',
    'month': '2026-12',
    'tabs': {'all': 1, 'unpaid': 1, 'receipts_pending': 0},
    'kpis': {
      'called': {'amount': money(65000), 'count': 1},
      'collected': {'amount': money(30000), 'rate_percent': 46},
      'outstanding': {'amount': money(35000), 'count': 1},
      'receipts': {'issued': 0, 'awaiting_payment': 1},
    },
    'totals': {
      'called': money(65000),
      'collected': money(30000),
      'outstanding': money(35000),
    },
    'choices': {
      'mandants': <Object?>[],
      'properties': [
        {'id': _propertyId, 'label': 'Résidence Le Roux'},
      ],
      'letting_kinds': ['furnished', 'unfurnished'],
    },
    'due_to_call': dueToCall,
  },
};

Map<String, Object?> balanceJson({int owing = 35000, int advance = 0}) => {
  'data': {
    'lease_id': leaseId,
    'balance': money(owing),
    'overdue': money(owing),
    'advance': money(advance),
    'unpaid_count': owing > 0 ? 1 : 0,
    'oldest_unpaid_due_date': owing > 0 ? '2026-12-05' : null,
  },
};

Map<String, Object?> rolesJson({
  String collection = 'write',
  String operations = 'write',
  String refunds = 'write_two_factor',
}) => {
  'data': {
    'current_role': 'owner',
    'domains': [
      {
        'key': 'rent_collection',
        'levels': {'owner': collection},
        'two_factor': false,
      },
      {
        'key': 'rent_operations',
        'levels': {'owner': operations},
        'two_factor': false,
      },
      {
        'key': 'rent_refunds',
        'levels': {'owner': refunds},
        'two_factor': true,
      },
    ],
  },
};

String get rentBase => '/org/$agencyOrgId/rent';

/// Serveur de test : lectures par défaut, écritures reconnues, le reste
/// lève une erreur explicite via `null`.
class RentApi({final Object? Function(RecordedCall call)? onWrite}) {
  Map<String, Object?> installmentBody = installmentJson(withLines: true);
  List<Object?> payments = [paymentJson()];
  List<Object?> receipts = [receiptJson()];
  Map<String, Object?> rolesBody = rolesJson();
  Map<String, Object?> overviewBody = overviewJson();
  Map<String, Object?> balanceBody = balanceJson();
  Map<String, Object?> onlineBody = onlinePaymentsJson();
  bool offline = false;

  Object? call(RecordedCall call) {
    if (offline) return networkFailure();
    if (call.method != 'GET' && call.method != 'DOWNLOAD') {
      return onWrite?.call(call);
    }
    final org = '/org/$agencyOrgId';
    if (!call.path.startsWith(org)) return null;
    return switch (call.path.substring(org.length)) {
      '/roles' => rolesBody,
      '/leases' => page([leaseSummary()]),
      '/leases/$leaseId' => {'data': leaseDetailJson()},
      '/online-payments/overview' => onlineBody,
      '/rent/overview' => overviewBody,
      '/rent/installments' =>
        call.query?['status'] != null &&
                call.query!['status'] != installmentBody['status']
            ? page([])
            : page([installmentBody]),
      '/rent/installments/$installmentId' => {'data': installmentBody},
      '/rent/payments' => page(payments),
      '/rent/payments/$paymentId' => {'data': paymentJson()},
      '/rent/receipts' => page(receipts),
      '/rent/receipts/$receiptId' => {'data': receiptJson()},
      '/rent/leases/$leaseId/balance' => balanceBody,
      '/rent/installments/$installmentId/notice/download' ||
      '/rent/receipts/$receiptId/download' => Uint8List.fromList(
        '%PDF-1.7\n%fake'.codeUnits,
      ),
      _ => null,
    };
  }
}

ApiException twoFactorRequired() => problem(
  403,
  'two_factor_required',
  'Activez la double authentification sur votre compte pour accéder à cette organisation.',
);
