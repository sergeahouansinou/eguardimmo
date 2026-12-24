import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';

const accountId = '01a24d16-88da-72a2-89dd-24d63e1a7378';
const trustAccountId = '01a24d16-88da-72a2-89dd-24d63e1a7379';
const statementId = '01a24d18-ded6-715b-955f-c2066e226b42';
const lineId = '01a24d23-dd86-717b-b246-f01ed0f14963';
const creditLineId = '01a24d23-dd86-717b-b246-f01ed0f14964';
const suggestionId = '01a24d23-dd87-7000-8000-000000000001';
const matchId = '01a24d23-dad5-70d9-b8b5-fc473248843a';
const journalLineId = '01a24d16-88d1-729b-9006-87f05f2ef6a3';
const reconciliationId = '01a24d16-88eb-73a3-a01e-8c727acc2c23';
const ruleId = '01a24d16-88e2-70c7-8822-c3660b07f14c';
const leaseId = '01a24d16-88e2-70c7-8822-c3660b07f14d';
const paymentId = '01a24d16-88e2-70c7-8822-c3660b07f14e';

String get bankingBase => '/org/$agencyOrgId/banking';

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

Map<String, Object?> csvProfileJson() => {
  'delimiter': ';',
  'date_format': 'd/m/Y',
  'decimal_separator': ',',
  'columns': {'booking_date': 'Date', 'label': 'Libellé', 'amount': 'Montant'},
  'encoding': 'UTF-8',
  'has_header': true,
  'thousands_separator': '',
};

Map<String, Object?> accountJson({
  String id = accountId,
  String role = 'bank',
  String label = 'Compte courant agence',
  String status = 'active',
  bool withProfile = true,
}) => {
  'id': id,
  'ledger_role': role,
  'label': label,
  'bank_name': 'Banque Rhône',
  'holder_name': 'Agence Rhône Immo',
  'identifier_kind': 'iban',
  'last4': '0189',
  'country': 'FR',
  'currency': 'EUR',
  'status': status,
  'reconciliation_from': '2026-01-01',
  'opening_bank_balance': money(125000),
  'replaces_id': null,
  'csv_profile': withProfile ? csvProfileJson() : null,
  'last_reconciled_on': '2026-11-30',
  'closed_at': status == 'closed' ? '2026-12-10T09:00:00+00:00' : null,
  'created_at': '2026-01-02T08:00:00+00:00',
};

Map<String, Object?> countsJson() => {
  'unmatched': 4,
  'suggested': 2,
  'matched': 31,
  'ignored': 1,
  'reconciliations': 11,
};

Map<String, Object?> overviewJson({bool withAccount = true}) => {
  'account': withAccount
      ? {
          'id': accountId,
          'label': 'Compte courant agence',
          'bank_name': 'Banque Rhône',
          'last4': '0189',
          'ledger_role': 'bank',
          'currency': 'EUR',
        }
      : null,
  'balance_as_of': withAccount ? '2026-12-18' : null,
  'bank_balance': withAccount ? money(482050) : null,
  'bank_balance_source': withAccount ? 'statement' : null,
  'book_balance': withAccount ? money(480000) : null,
  'gap': withAccount ? money(2050) : null,
  'counts': countsJson(),
  'last_statement': withAccount
      ? {
          'id': statementId,
          'period_from': '2026-12-01',
          'period_to': '2026-12-18',
          'source': 'csv',
        }
      : null,
  'last_reconciled_on': withAccount ? '2026-11-30' : null,
};

Map<String, Object?> statementJson({
  String id = statementId,
  String? voidedAt,
  String? voidReason,
}) => {
  'id': id,
  'bank_account_id': accountId,
  'source': 'csv',
  'statement_ref': 'RLV-2026-12',
  'period_from': '2026-12-01',
  'period_to': '2026-12-18',
  'opening_balance': money(125000),
  'closing_balance': money(482050),
  'currency': 'EUR',
  'lines_total': 12,
  'lines_imported': 10,
  'lines_duplicated': 2,
  'lines_rejected': 0,
  'is_copy': false,
  'has_file': true,
  'voided_at': voidedAt,
  'void_reason': voidReason,
  'created_at': '2026-12-19T08:30:00+00:00',
};

Map<String, Object?> suggestionJson({String confidence = 'exact'}) => {
  'id': suggestionId,
  'statement_line_id': lineId,
  'rule': 'rent_installment',
  'confidence': confidence,
  'preselected': confidence != 'weak',
  'score': 95,
  'action': 'settle_lease',
  'targets': [
    {'type': 'lease', 'id': leaseId, 'amount': 35000},
  ],
  'explanation': {
    'codes': ['amount_equals_outstanding', 'tenant_name_in_label'],
  },
  'computed_at': '2026-12-19T08:31:00+00:00',
};

Map<String, Object?> lineJson({
  String id = lineId,
  String direction = 'credit',
  String state = 'unmatched',
  int amount = 35000,
  bool withSuggestion = true,
  String? matchId,
  int lockVersion = 3,
}) => {
  'id': id,
  'statement_id': statementId,
  'bank_account_id': accountId,
  'booking_date': '2026-12-12',
  'value_date': '2026-12-13',
  'direction': direction,
  'amount': money(amount),
  'signed_amount': money(direction == 'credit' ? amount : -amount),
  'original_amount': null,
  'reversal': false,
  'bank_reference': 'REF-8841',
  'end_to_end_id': null,
  'transaction_code': 'PMNT',
  'label': 'VIR SEPA HERNANDEZ LOYER DECEMBRE',
  'remittance_reference': 'LOYER-12',
  'counterparty_name': 'Camille Hernandez',
  'counterparty_last4': '4321',
  'state': state,
  'ignore_reason': state == 'ignored' ? 'internal_transfer' : null,
  'lock_version': lockVersion,
  'match_id': matchId,
  'suggestion': withSuggestion ? suggestionJson() : null,
};

Map<String, Object?> bookLineJson({int amount = 35000}) => {
  'line_id': journalLineId,
  'entry_reference': 'ECR-2026-0412',
  'entry_date': '2026-12-12',
  'entry_label': 'Loyer décembre – Hernandez',
  'side': 'debit',
  'amount': money(amount),
  'is_reversal': false,
  'is_reversed': false,
};

Map<String, Object?> matchJson({String? undoneAt}) => {
  'id': matchId,
  'bank_account_id': accountId,
  'kind': 'manual',
  'rule': null,
  'confidence': null,
  'explanation': null,
  'matched_by_user_id': 'u1',
  'undone_at': undoneAt,
  'undo_reason': undoneAt == null ? null : 'Erreur de saisie',
  'created_at': '2026-12-19T09:00:00+00:00',
  'items': [
    {'side': 'statement_line', 'ref_id': lineId, 'amount': money(35000)},
    {'side': 'journal_line', 'ref_id': journalLineId, 'amount': money(35000)},
  ],
};

Map<String, Object?> reconciliationJson({
  String status = 'draft',
  bool validatable = true,
  bool hasGap = false,
  int unexplained = 0,
}) => {
  'id': reconciliationId,
  'bank_account_id': accountId,
  'as_of': '2026-11-30',
  'currency': 'EUR',
  'status': status,
  'bank_balance_source': 'statement',
  'bank_balance': money(482050),
  'has_balance_proof': true,
  'book_balance': money(480000),
  'unmatched_lines_total': money(2050),
  'unmatched_entries_total': money(0),
  'ignored_total': money(0),
  'timing_difference': money(2050 - unexplained),
  'unexplained_difference': money(unexplained),
  'has_gap': hasGap,
  'validatable': validatable,
  'items': {
    'unmatched_lines': [
      {'id': lineId, 'direction': 'credit', 'amount': 2050},
    ],
    'ignored_lines': <Object?>[],
    'unmatched_entries': <Object?>[],
    'gaps': hasGap
        ? [
            {'expected_opening': 100000, 'actual_opening': 90000},
          ]
        : <Object?>[],
    'truncated': false,
  },
  'validated_by_user_id': null,
  'validated_at': status == 'validated' ? '2026-12-01T10:00:00+00:00' : null,
  'supersedes_id': null,
  'created_at': '2026-12-01T09:00:00+00:00',
};

Map<String, Object?> ruleJson({bool active = true}) => {
  'id': ruleId,
  'name': 'Frais de tenue de compte',
  'label_contains': 'FRAIS TENUE',
  'has_counterparty': false,
  'transaction_code': null,
  'amount_min': null,
  'amount_max': 2000,
  'direction': 'debit',
  'action': 'suggest_bank_charges',
  'target_lease_id': null,
  'ignore_reason': null,
  'confidence': 'strong',
  'position': 1,
  'active': active,
  'lock_version': 2,
};

Map<String, Object?> previewJson() => {
  'statement_ref': 'RLV-2026-12',
  'period_from': '2026-12-01',
  'period_to': '2026-12-18',
  'currency': 'EUR',
  'lines_total': 12,
  'would_import': 10,
  'would_duplicate': 2,
  'already_imported': 0,
  'rejected': [
    {'line': 7, 'code': 'invalid_amount'},
  ],
  'is_copy': false,
  'lines': [
    {
      'number': 1,
      'booking_date': '2026-12-12',
      'direction': 'credit',
      'amount': money(35000),
      'label': 'VIR LOYER',
    },
  ],
};

Map<String, Object?> onlinePaymentJson({
  String state = 'paid',
  String status = 'succeeded',
  String? failureCode,
}) => {
  'id': paymentId,
  'created_at': '2026-12-15T10:00:00+00:00',
  'confirmed_at': state == 'paid' ? '2026-12-15T10:02:00+00:00' : null,
  'lease': {'id': leaseId, 'reference': 'BL-2026-71891'},
  'tenant': {'id': 't1', 'name': 'Camille Hernandez'},
  'unit': {
    'id': 'u1',
    'reference': 'LOT-49335',
    'property_id': 'p1',
    'property_name': 'Résidence Le Roux',
  },
  'method': 'card',
  'amount': money(35000),
  'fees': {
    'total': money(520),
    'provider': money(420),
    'application': money(100),
  },
  'net': money(34480),
  'status': status,
  'state': state,
  'failure_code': failureCode,
};

Map<String, Object?> onlinePageJson({
  List<Object?>? items,
  int lastPage = 1,
}) => {
  'data': items ?? [onlinePaymentJson()],
  'links': {'first': null, 'last': null, 'prev': null, 'next': null},
  'meta': {
    'page': 1,
    'per_page': 100,
    'total': 1,
    'last_page': lastPage,
    'as_of': '2026-12-21T08:00:00+00:00',
    'tabs': {'all': 1, 'paid': 1, 'processing': 0, 'failed': 0},
    'kpis': {
      'paid': {'month': '2026-12', 'amount': money(35000), 'count': 1},
      'processing': {'amount': money(0), 'count': 0},
      'failed': {'month': '2026-12', 'count': 0, 'latest': null},
      'fees': {'month': '2026-12', 'amount': money(520), 'pending_count': 0},
    },
    'choices': <String, Object?>{},
  },
};

Map<String, Object?> paymentAccountJson({
  String status = 'pending',
  String? url,
  String provider = 'stripe',
}) => {
  'data': {
    'provider': provider,
    'status': status,
    'ready': status == 'ready',
    'onboarded_at': status == 'ready' ? '2026-12-10T09:00:00+00:00' : null,
    'onboarding_url': url,
  },
};

Map<String, Object?> rolesJson({String banking = 'write_two_factor'}) => {
  'data': {
    'current_role': 'owner',
    'domains': [
      for (final key in ['banking', 'banking_accounts', 'psp_account'])
        {
          'key': key,
          'levels': {'owner': banking},
          'two_factor': true,
        },
    ],
  },
};

ApiException twoFactorRequired() => problem(
  403,
  'two_factor_required',
  'Activez la double authentification sur votre compte pour accéder à cette organisation.',
);

/// Serveur de test : lectures par défaut, écritures reconnues via [onWrite].
class BankingApi({final Object? Function(RecordedCall call)? onWrite}) {
  Map<String, Object?> rolesBody = rolesJson();
  List<Object?> accounts = [
    accountJson(),
    accountJson(
      id: trustAccountId,
      role: 'trust_bank',
      label: 'Compte mandants',
    ),
  ];
  List<Object?> lines = [
    lineJson(),
    lineJson(
      id: creditLineId,
      direction: 'debit',
      amount: 1500,
      withSuggestion: false,
    ),
  ];
  Map<String, Object?> lineBody = lineJson();
  List<Object?> bookLines = [bookLineJson()];
  List<Object?> statements = [statementJson()];
  List<Object?> reconciliations = [reconciliationJson()];
  List<Object?> rules = [ruleJson()];
  Map<String, Object?> overviewBody = overviewJson();
  Map<String, Object?> onlineBody = onlinePageJson();
  Map<String, Object?> paymentAccountBody = paymentAccountJson(status: 'ready');

  Object? call(RecordedCall call) {
    if (call.method != 'GET') return onWrite?.call(call);
    final org = '/org/$agencyOrgId';
    if (!call.path.startsWith(org)) return null;
    final rest = call.path.substring(org.length);
    return switch (rest) {
      '' => {
        'data': {'id': agencyOrgId, 'currency': 'EUR'},
      },
      '/roles' => rolesBody,
      '/banking/accounts' => page(accounts),
      '/banking/accounts/$accountId' => {'data': accountJson()},
      '/banking/overview' => {'data': overviewBody},
      '/banking/counts' => {'data': countsJson()},
      '/banking/statements' => page(statements),
      '/banking/statements/$statementId' => {'data': statementJson()},
      '/banking/lines' => page(lines),
      '/banking/lines/$lineId' => {'data': lineBody},
      '/banking/suggestions' => page([suggestionJson()]),
      '/banking/book-lines' => page(bookLines),
      '/banking/matches/$matchId' => {'data': matchJson()},
      '/banking/reconciliations' => page(reconciliations),
      '/banking/reconciliations/$reconciliationId' => {
        'data': reconciliations.first,
      },
      '/banking/rules' => page(rules),
      '/online-payments/overview' => onlineBody,
      '/payments/account' => paymentAccountBody,
      '/leases' => page(const []),
      _ => null,
    };
  }
}
