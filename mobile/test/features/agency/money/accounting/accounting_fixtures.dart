import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_exception.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';

final base = '/org/$agencyOrgId/accounting';
const receivableId = '01a24d16-9a10-7a10-8a10-000000000001';
const bankId = '01a24d16-9a10-7a10-8a10-000000000002';
const entryId = '01a24d23-0001-7000-8000-000000000001';
const reversalId = '01a24d23-0001-7000-8000-000000000002';
const lineA = '01a24d23-0002-7000-8000-00000000000a';
const lineB = '01a24d23-0002-7000-8000-00000000000b';
const lineC = '01a24d23-0002-7000-8000-00000000000c';
const matchId = '01a24d23-0003-7000-8000-000000000001';
const partyId = '01a24d16-88d1-729b-9006-87f05f2ef6a3';
const leaseId = '01a24d16-88da-72a2-89dd-24d63e1a7378';

Map<String, Object?> money(int amount, [String currency = 'EUR']) => {
  'amount': amount,
  'currency': currency,
};

Map<String, Object?> accountRef(
  String id,
  String code,
  String label,
  String role,
) => {'id': id, 'code': code, 'label': label, 'role': role};

Map<String, Object?> receivable() =>
    accountRef(receivableId, '411000', 'Locataires', 'tenant_receivable');

Map<String, Object?> accountJson({
  String id = receivableId,
  String code = '411000',
  String label = 'Locataires',
  String role = 'tenant_receivable',
  String side = 'debit',
  int balance = 70000,
  bool withMovements = true,
}) => {
  ...accountRef(id, code, label, role),
  'normal_side': side,
  'balances': [money(balance)],
  if (withMovements)
    'movements': [
      {
        'opening_balance': money(0),
        'debit': money(balance + 35000),
        'credit': money(35000),
        'closing_balance': money(balance),
      },
    ],
};

Map<String, Object?> accountsBody() => {
  'data': [
    accountJson(),
    accountJson(
      id: bankId,
      code: '512000',
      label: 'Banque',
      role: 'bank',
      balance: 35000,
    ),
  ],
};

Map<String, Object?> summaryBody() => {
  'data': {
    'as_of': '2026-12-21',
    'tenant_debts': {'amount': money(70000), 'debtor_accounts': 2},
    'owner_payable': money(52500),
    'trust_bank': money(0),
    'bank': money(35000),
    'unmatched': {'count': 3, 'since': '2026-01-05'},
  },
};

Map<String, Object?> ledgerLine({
  String id = lineA,
  String label = 'Loyer décembre 2026',
  int debit = 70000,
  int credit = 0,
  int balance = 70000,
  Map<String, Object?>? match,
}) => {
  'id': id,
  'entry_id': entryId,
  'reference': 'RENT-2026-000001',
  'date': '2026-12-01',
  'journal': 'rent',
  'label': label,
  'debit': money(debit),
  'credit': money(credit),
  'balance': money(balance),
  'match': match,
};

Map<String, Object?> ledgerBody({bool empty = false}) => {
  'data': {
    'account': {...receivable(), 'normal_side': 'debit'},
    'from': '2026-01-01',
    'to': '2026-12-21',
    'opening_balance': money(0),
    'groups': empty
        ? <Object?>[]
        : [
            {
              'party': {'id': partyId, 'name': 'Camille Hernandez'},
              'opening_balance': money(0),
              'lines': [
                ledgerLine(),
                ledgerLine(
                  id: lineB,
                  label: 'Paiement virement',
                  debit: 0,
                  credit: 35000,
                  balance: 35000,
                ),
              ],
              'debit': money(70000),
              'credit': money(35000),
              'closing_balance': money(35000),
            },
          ],
    'debit': money(empty ? 0 : 70000),
    'credit': money(empty ? 0 : 35000),
    'closing_balance': money(empty ? 0 : 35000),
  },
};

Map<String, Object?> journalLine({
  String id = lineA,
  String label = 'Loyer décembre 2026',
  int debit = 70000,
  int credit = 0,
  Map<String, Object?>? match,
  Map<String, Object?>? party,
  String? lease = leaseId,
  int? balance,
}) => {
  'id': id,
  'entry_id': entryId,
  'reference': 'RENT-2026-000001',
  'position': 1,
  'date': '2026-12-01',
  'journal': 'rent',
  'label': label,
  'account': receivable(),
  'party': party ?? {'id': partyId, 'name': 'Camille Hernandez'},
  'lease_id': lease,
  'debit': money(debit),
  'credit': money(credit),
  'balance': balance == null ? null : money(balance),
  'match': match,
  'is_reversal': false,
};

Map<String, Object?> linesBody({int total = 3, int page = 1}) => {
  'data': {
    'lines': [
      journalLine(),
      journalLine(
        id: lineB,
        label: 'Paiement virement',
        debit: 0,
        credit: 70000,
      ),
      journalLine(
        id: lineC,
        label: 'Régularisation',
        debit: 0,
        credit: 5000,
        match: {'id': matchId, 'code': 'A0001'},
      ),
    ],
    'groups': <Object?>[],
  },
  'meta': {
    'page': page,
    'per_page': 25,
    'total': total,
    'debit': money(70000),
    'credit': money(75000),
    'journals': <Object?>['rent'],
  },
};

Map<String, Object?> entryJson({
  String id = entryId,
  String? reversalOf,
  bool withLines = true,
}) => {
  'id': id,
  'reference': 'RENT-2026-000001',
  'fiscal_year': 2026,
  'number': 1,
  'journal': 'rent',
  'entry_date': '2026-12-01',
  'label': 'Loyer décembre 2026',
  'source': {
    'type': 'installment',
    'id': '01a24d18-ded6-715b-955f-c2066e226b42',
  },
  'reversal_of_id': reversalOf,
  'posted_at': '2026-12-01T08:00:00+00:00',
  if (withLines)
    'lines': [
      {
        'id': lineA,
        'position': 1,
        'account': receivable(),
        'debit': money(70000),
        'credit': money(0),
        'lease_id': leaseId,
        'party_id': partyId,
        'item': {'type': 'rent'},
      },
      {
        'id': lineB,
        'position': 2,
        'account': accountRef(
          bankId,
          '706000',
          'Produits de loyers',
          'rent_revenue',
        ),
        'debit': money(0),
        'credit': money(70000),
        'lease_id': leaseId,
        'party_id': null,
        'item': null,
      },
    ]
  else
    'lines_count': 2,
};

Map<String, Object?> entriesBody({String? next}) => {
  'data': [entryJson(withLines: false)],
  'links': {'first': null, 'last': null, 'prev': null, 'next': null},
  'meta': {
    'path': 'https://api-stagging.eguardimmo.com/api/v1/x',
    'per_page': 25,
    'next_cursor': next,
    'prev_cursor': null,
  },
};

Map<String, Object?> partiesBody({int total = 1}) => {
  'data': [
    {
      'party': {'id': partyId, 'name': null},
      'balance': money(70000),
      'lines': 2,
    },
  ],
  'meta': {'page': 1, 'per_page': 25, 'total': total, 'balance': money(70000)},
};

Map<String, Object?> movementsBody({int total = 2, int page = 1}) => {
  'data': {
    'opening_balance': money(0),
    'debit': money(70000),
    'credit': money(35000),
    'closing_balance': money(35000),
    'summary': {
      'as_of': '2026-12-21',
      'balance': money(35000),
      'called': money(70000),
      'paid': money(35000),
      'deposit_held': money(70000),
      'last_payment_on': '2026-12-05',
    },
    'lines': [
      journalLine(balance: 70000),
      journalLine(
        id: lineB,
        label: 'Paiement virement',
        debit: 0,
        credit: 35000,
        balance: 35000,
      ),
    ],
  },
  'meta': {
    'page': page,
    'per_page': 25,
    'total': total,
    'debit': money(70000),
    'credit': money(35000),
    'journals': <Object?>['rent'],
  },
};

Map<String, Object?> periodsBody() => {
  'data': [
    {
      'id': '01a24d23-0004-7000-8000-000000000001',
      'month': '2026-10',
      'period_start': '2026-10-01',
      'period_end_exclusive': '2026-11-01',
      'closed_at': '2026-11-03T09:00:00+00:00',
      'closed_by_user_id': '01a24d16-88d1-729b-9006-87f05f2ef6a3',
      'closing_cutoff': '2026-11-01T00:00:00+00:00',
    },
  ],
};

final csvBytes = Uint8List.fromList('Date;Montant\r\n'.codeUnits);
final pdfBytes = Uint8List.fromList('%PDF-1.7 export'.codeUnits);

/// Serveur simulé de la comptabilité : réponses calquées sur le vrai staging.
class AccountingApi() {
  bool noAccounts = false;
  String matchingLevel = 'write';
  ApiException? failure;
  Object? matchFailure;
  List<Map<String, Object?>> matches = [];

  Object? call(RecordedCall call) {
    if (failure case final error?) return error;
    if (call.method == 'POST' && call.path == '$base/ledger/matches') {
      matches.add({'body': call.body, 'headers': call.headers});
      return switch (matchFailure) {
        final ApiException error => error,
        _ => {
          'data': {
            'id': matchId,
            'code': 'A0002',
            'account_id': receivableId,
            'party_id': partyId,
          },
        },
      };
    }
    if (call.method == 'DELETE' &&
        call.path == '$base/ledger/matches/$matchId') {
      return null;
    }
    if (call.method == 'DOWNLOAD') {
      return call.path.contains('format=pdf') ? pdfBytes : csvBytes;
    }
    if (call.method != 'GET') return null;
    final path = call.path;
    if (path == '/org/$agencyOrgId/roles') {
      return {
        'data': {
          'current_role': 'accountant',
          'domains': [
            {
              'key': 'accounting_matching',
              'levels': {'accountant': matchingLevel},
            },
          ],
        },
      };
    }
    if (path == '$base/accounts') {
      return noAccounts ? {'data': <Object?>[]} : accountsBody();
    }
    if (path == '$base/ledger/summary') return summaryBody();
    if (path == '$base/ledger') return ledgerBody();
    if (path == '$base/lines') {
      return linesBody(page: call.query?['page'] as int? ?? 1);
    }
    if (path == '$base/entries') return entriesBody();
    if (path == '$base/entries/$entryId') return {'data': entryJson()};
    if (path == '$base/entries/$reversalId') {
      return {'data': entryJson(id: reversalId, reversalOf: entryId)};
    }
    if (path == '$base/periods') return periodsBody();
    if (path == '$base/accounts/$receivableId/parties') return partiesBody();
    if (path == '$base/leases/$leaseId/movements') return movementsBody();
    return agencyApi(call);
  }
}
