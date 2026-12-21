import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';

const mandantId = '01a24d16-88d1-729b-9006-87f05f2ef6a3';
const otherMandantId = '01a24d16-88d1-729b-9006-87f05f2ef6a4';
const batchId = '01a24d30-0000-7000-8000-000000000001';
const itemId = '01a24d30-0000-7000-8000-000000000002';
const otherItemId = '01a24d30-0000-7000-8000-000000000003';
const holdId = '01a24d30-0000-7000-8000-000000000004';
const depositId = '01a24d30-0000-7000-8000-000000000005';
const requestId = '01a24d30-0000-7000-8000-000000000006';
const mandateId = '01a24d30-0000-7000-8000-000000000007';
const reportId = '01a24d30-0000-7000-8000-000000000008';

String get fundsBase => '/org/$agencyOrgId/owner-funds';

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

Map<String, Object?> rolesJson({
  String funds = 'write',
  String sensitive = 'write_two_factor',
}) => {
  'data': {
    'current_role': 'owner',
    'domains': [
      {
        'key': 'owner_funds',
        'levels': {'owner': funds},
        'two_factor': false,
      },
      {
        'key': 'owner_funds_sensitive',
        'levels': {'owner': sensitive},
        'two_factor': true,
      },
    ],
  },
};

Map<String, Object?> evaluationJson({
  String id = mandantId,
  int net = 125000,
  String? exclusion,
}) => {
  'mandant_party_id': id,
  'payable': money(net + 12000),
  'in_transit': money(0),
  'called_not_collected': money(0),
  'fees_due': money(12000),
  'fees_estimated': money(0),
  'reserve': money(0),
  'full_hold': false,
  'net_payable': money(net),
  'bank_last4': '4821',
  'exclusion_reason': exclusion,
};

Map<String, Object?> previewJson({bool truncated = false}) => {
  'data': [
    evaluationJson(),
    evaluationJson(id: otherMandantId, net: 0, exclusion: 'active_hold'),
  ],
  'meta': {'limit': 50, 'truncated': truncated},
};

Map<String, Object?> itemJson({
  String id = itemId,
  String status = 'included',
  String? exclusion,
  int net = 125000,
  String? reference,
  String? failure,
}) => {
  'id': id,
  'batch_id': batchId,
  'mandant_party_id': mandantId,
  'status': status,
  'exclusion_reason': exclusion,
  'net_amount': money(net),
  'fees_settled_amount': money(12000),
  'bank_last4': '4821',
  'executed_on': status == 'paid' ? '2026-12-18' : null,
  'bank_reference': reference,
  'executed_solo': false,
  'failure_reason': failure,
  'lock_version': 1,
};

Map<String, Object?> batchJson({
  String status = 'draft',
  List<Object?>? items,
  int lockVersion = 3,
}) => {
  'id': batchId,
  'number': 'RV-2026-0012',
  'status': status,
  'currency': 'EUR',
  'lock_version': lockVersion,
  'second_approver_required': false,
  'validated_at': status == 'draft' ? null : '2026-12-17T09:00:00+00:00',
  'cancelled_at': null,
  'cancel_reason': null,
  'created_at': '2026-12-16T08:00:00+00:00',
  'items': ?items,
};

Map<String, Object?> batchContextJson() => {
  'scheduled_on': '2026-12-20',
  'totals': {'net': money(125000), 'fees_settled': money(12000)},
  'funds': {
    'trust_bank': money(900000),
    'required': money(500000),
    'surplus': money(400000),
  },
  'controls': {
    'bank_accounts': {'ok': 1, 'total': 1},
    'mandates': {'in_force': 1, 'total': 1},
    'funds': {'covered': true},
  },
  'items': [
    {
      'id': itemId,
      'mandant': {'id': mandantId, 'display_name': 'Claire Martin'},
      'unit_count': 2,
      'label': 'Résidence des Lilas',
    },
  ],
};

Map<String, Object?> overviewJson() => {
  'month': '2026-12',
  'available': true,
  'kpis': {
    'to_pay': {'payable': money(125000), 'scheduled_on': '2026-12-20'},
    'last_run': {
      'batch_id': batchId,
      'number': 'RV-2026-0011',
      'executed_on': '2026-11-20',
      'transfers': 3,
      'total': money(410000),
    },
  },
  'unpaid': {'installments': 1, 'unit_count': 1, 'amount': money(85000)},
  'counts': {'paid': 3},
  'rows': [
    {
      'mandant': {'id': mandantId, 'display_name': 'Claire Martin'},
      'unit_count': 2,
      'collected': money(137000),
      'fees': money(12000),
      'payable': money(125000),
      'bank_last4': '4821',
      'scheduled_on': '2026-12-20',
      'state': 'to_pay',
      'blocked_reason': null,
      'batch_id': null,
    },
    {
      'mandant': {'id': otherMandantId, 'display_name': 'Paul Durand'},
      'unit_count': 1,
      'collected': money(0),
      'fees': null,
      'payable': money(0),
      'bank_last4': null,
      'scheduled_on': null,
      'state': 'blocked',
      'blocked_reason': 'active_hold',
      'batch_id': null,
    },
  ],
};

Map<String, Object?> mandantDetailJson({String reportStatus = 'generated'}) => {
  'month': '2026-12',
  'available': true,
  'mandant': {'id': mandantId, 'display_name': 'Claire Martin'},
  'scheduled_on': '2026-12-20',
  'units': [
    {
      'unit': {'reference': 'Lot A12', 'property_name': 'Résidence des Lilas'},
      'tenants': [
        {'display_name': 'Camille Hernandez'},
      ],
      'collected': money(137000),
      'fees': money(12000),
      'net': money(125000),
    },
  ],
  'calculation': {
    'collected': money(137000),
    'fees_net': money(10000),
    'fees_tax': money(2000),
    'works': money(0),
    'net': money(125000),
  },
  'beneficiary': {'name': 'Claire Martin', 'bank_last4': '4821'},
  'report': {'id': reportId, 'status': reportStatus, 'number': 'CRG-2026-12'},
};

Map<String, Object?> historyEntryJson({String status = 'paid'}) => {
  'id': itemId,
  'batch_id': batchId,
  'batch_number': 'RV-2026-0011',
  'status': status,
  'executed_on': '2026-11-20',
  'net': money(410000),
  'fees_settled': money(30000),
  'bank_last4': '4821',
  'bank_reference': 'VIR-1120',
  'mandant': {'id': mandantId, 'display_name': 'Claire Martin'},
};

Map<String, Object?> holdJson({bool released = false}) => {
  'id': holdId,
  'mandant_party_id': mandantId,
  'kind': 'reserve',
  'amount': money(50000),
  'reason': 'works_reserve',
  'comment': 'Toiture à refaire',
  'released_at': released ? '2026-12-19T10:00:00+00:00' : null,
  'created_at': '2026-12-10T10:00:00+00:00',
};

Map<String, Object?> feeJson() => {
  'id': '01a24d30-0000-7000-8000-000000000009',
  'mandate_id': mandateId,
  'mandant_party_id': mandantId,
  'month': '2026-11',
  'base_rent': money(137000),
  'base_charges': money(10000),
  'fee_kind': 'percentage',
  'rate_bp': 750,
  'minimum_applied': false,
  'fee_net': money(10275),
  'tax_amount': money(2055),
  'fee_total': money(12330),
  'carried_net': money(0),
  'invoice_id': null,
  'credit_note_id': null,
};

Map<String, Object?> mandateJson() => {
  'id': mandateId,
  'reference': 'MD-2026-004',
  'status': 'active',
  'currency': 'EUR',
  'mandant': {'display_name': 'Claire Martin', 'is_anonymized': false},
  'terms': {
    'fee_kind': 'percentage',
    'fee_basis_points': 800,
    'fee_flat_amount': null,
    'fee_base': 'rent',
    'fee_minimum_amount': money(5000),
    'fee_tax_mode': 'excl_tax',
  },
};

Map<String, Object?> simulationJson() => {
  'data': [
    {
      'month': '2026-11',
      'base_rent': money(137000),
      'base_charges': money(10000),
      'current': {
        'source': 'statement',
        'fee_net': money(10275),
        'tax_amount': money(2055),
        'fee_total': money(12330),
        'minimum_applied': false,
      },
      'simulated': {
        'source': 'simulation',
        'fee_net': money(10960),
        'tax_amount': money(2192),
        'fee_total': money(13152),
        'minimum_applied': false,
      },
      'difference': {'fee_total': money(822)},
    },
  ],
  'meta': {
    'reason': null,
    'totals': {
      'simulated_fee_total': money(13152),
      'current_fee_total': money(12330),
      'difference_fee_total': money(822),
    },
  },
};

Map<String, Object?> coverageJson({bool covered = true}) => {
  'data': {
    'trust_bank': money(900000),
    'owner_payable': money(300000),
    'payouts_in_transit': money(50000),
    'security_deposits': money(100000),
    'tenant_advances': money(50000),
    'required': money(500000),
    'surplus': money(400000),
    'covered': covered,
  },
};

Map<String, Object?> depositJson({String status = 'pending'}) => {
  'id': depositId,
  'status': status,
  'amount': money(100000),
  'executed_on': '2026-12-15',
  'bank_reference': 'APPORT-1215',
  'second_approver_required': false,
  'confirmed_at': status == 'confirmed' ? '2026-12-16T09:00:00+00:00' : null,
  'confirmed_solo': false,
  'created_at': '2026-12-15T09:00:00+00:00',
};

Map<String, Object?> transferJson() => {
  'id': '01a24d30-0000-7000-8000-00000000000a',
  'direction': 'withdraw_fees',
  'amount': money(12000),
  'executed_on': '2026-12-18',
  'bank_reference': null,
};

Map<String, Object?> periodJson(String month) => {
  'id': '01a24d30-0000-7000-8000-00000000000b',
  'month': month,
  'closed_at': '2026-12-02T08:00:00+00:00',
};

Map<String, Object?> closingJson({
  bool closed = false,
  List<String> blockers = const [],
}) => {
  'month': '2026-11',
  'closed': closed,
  'ended': true,
  'closed_through': null,
  'blockers': blockers,
  'steps': [
    {'key': 'rents_called', 'done': true},
    {'key': 'fees_computed', 'done': true},
    {'key': 'collections_reconciled', 'done': false},
  ],
};

Map<String, Object?> requestJson({String status = 'pending', int lock = 2}) => {
  'id': requestId,
  'mandant_party_id': mandantId,
  'status': status,
  'bank_last4': '7890',
  'holder_name': 'Claire Martin',
  'proof_file_id': '01a24d30-0000-7000-8000-00000000000c',
  'decided_at': null,
  'reject_reason': null,
  'lock_version': lock,
  'created_at': '2026-12-14T09:00:00+00:00',
};

Uint8List csvBytes() => Uint8List.fromList('numero;net\n'.codeUnits);

Uint8List pdfBytes() => Uint8List.fromList('%PDF-1.4 test'.codeUnits);

/// Serveur de test des fonds de tiers : les lectures répondent avec les
/// fixtures, les écritures sont enregistrées et gérées par [onWrite].
class OwnerFundsApi({var Object? Function(RecordedCall call)? onWrite}) {
  final Set<String> failing = {};
  Map<String, Object?> roles = rolesJson();
  List<Object?> batches = [batchJson()];
  Map<String, Object?> batch = batchJson(
    items: [
      itemJson(),
      itemJson(id: otherItemId, status: 'excluded', exclusion: 'manual'),
    ],
  );
  List<Object?> holds = [holdJson()];
  List<Object?> fees = [feeJson()];
  List<Object?> deposits = [depositJson()];
  List<Object?> requests = [requestJson()];
  Map<String, Object?> closing = closingJson();
  Map<String, Object?> coverage = coverageJson();
  Map<String, Object?> preview = previewJson();

  Object? call(RecordedCall call) {
    final org = '/org/$agencyOrgId';
    if (!call.path.startsWith(org)) return null;
    if (call.method != 'GET' && call.method != 'DOWNLOAD') {
      return onWrite?.call(call);
    }
    final tail = call.path.substring(org.length);
    if (failing.contains(tail)) return networkFailure();
    if (tail.startsWith('/parties/')) {
      return {
        'data': {
          'display_name': tail.endsWith(otherMandantId)
              ? 'Paul Durand'
              : 'Claire Martin',
          'is_anonymized': false,
        },
      };
    }
    return switch (tail) {
      '/roles' => roles,
      '/owner-funds/payouts/preview' => preview,
      '/owner-funds/mandants/$mandantId/account' => {'data': evaluationJson()},
      '/owner-funds/batches' => page(batches),
      '/owner-funds/batches/$batchId' => {'data': batch},
      '/owner-funds/batches/$batchId/export' => csvBytes(),
      '/owner-funds/holds' => page(holds),
      '/owner-funds/fees' => page(fees),
      '/owner-funds/trust/deposits' => page(deposits),
      '/owner-funds/trust/coverage' => coverage,
      '/owner-funds/payout-account-requests' => page(requests),
      '/owner-funds/payout-account-requests/$requestId/proof' => pdfBytes(),
      '/mandates' => page([mandateJson()]),
      '/accounting/periods' => {
        'data': [periodJson('2026-10')],
      },
      '/reporting/funds/payouts' => {'data': overviewJson()},
      '/reporting/funds/payouts/history' => page([historyEntryJson()]),
      '/reporting/funds/payouts/mandants/$mandantId' => {
        'data': mandantDetailJson(),
      },
      '/reporting/funds/payouts/batches/$batchId' => {
        'data': batchContextJson(),
      },
      '/reporting/funds/closing' => {'data': closing},
      '/reporting/management-reports/$reportId/pdf' => pdfBytes(),
      _ => null,
    };
  }
}

ApiException twoFactorRequired() => problem(
  403,
  'two_factor_required',
  'Activez la double authentification pour effectuer cette action.',
);
