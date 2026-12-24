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

Map<String, Object?> accountsBody({bool withExpenses = false}) => {
  'data': [
    accountJson(),
    accountJson(
      id: bankId,
      code: '512000',
      label: 'Banque',
      role: 'bank',
      balance: 35000,
    ),
    if (withExpenses)
      accountJson(
        id: expensesId,
        code: '5000',
        label: 'Charges',
        role: 'expenses',
        balance: 48000,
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
  required String id,
  required String reference,
  required String date,
  required String journal,
  required String label,
  int debit = 0,
  int credit = 0,
  required int balance,
  Map<String, Object?>? match,
}) => {
  'id': id,
  'entry_id': entryId,
  'reference': reference,
  'date': date,
  'journal': journal,
  'label': label,
  'debit': money(debit),
  'credit': money(credit),
  'balance': money(balance),
  'match': match,
};

Map<String, Object?> ledgerGroup(
  Map<String, Object?>? party,
  List<Map<String, Object?>> lines,
) {
  int sum(String side) => lines.fold(
    0,
    (total, line) =>
        total + ((line[side]! as Map<String, Object?>)['amount']! as int),
  );
  final debit = sum('debit');
  final credit = sum('credit');
  return {
    'party': party,
    'opening_balance': money(0),
    'lines': lines,
    'debit': money(debit),
    'credit': money(credit),
    'closing_balance': money(debit - credit),
  };
}

Map<String, Object?> ledgerEnvelope(
  Map<String, Object?> account,
  List<Map<String, Object?>> groups,
) {
  int sum(String side) => groups.fold(
    0,
    (total, group) =>
        total + ((group[side]! as Map<String, Object?>)['amount']! as int),
  );
  return {
    'data': {
      'account': {...account, 'normal_side': 'debit'},
      'from': '2026-01-01',
      'to': '2026-12-21',
      'opening_balance': money(0),
      'groups': groups,
      'debit': money(sum('debit')),
      'credit': money(sum('credit')),
      'closing_balance': money(sum('debit') - sum('credit')),
    },
  };
}

const otherPartyId = '01a24d16-88d1-729b-9006-87f05f2ef6b4';
const expensesId = '01a24d16-9a10-7a10-8a10-000000000003';
const lineD = '01a24d23-0002-7000-8000-00000000000d';
const lineE = '01a24d23-0002-7000-8000-00000000000e';
const lineF = '01a24d23-0002-7000-8000-00000000000f';

Map<String, Object?> ledgerBody({bool empty = false, String? party}) {
  final camille = ledgerGroup(
    {'id': partyId, 'name': 'Camille Hernandez'},
    [
      ledgerLine(
        id: lineA,
        reference: '2026-000001',
        date: '2026-12-01',
        journal: 'rent',
        label: 'Loyer décembre 2026',
        debit: 70000,
        balance: 70000,
      ),
      ledgerLine(
        id: lineB,
        reference: '2026-000003',
        date: '2026-12-05',
        journal: 'bank',
        label: 'Paiement virement',
        credit: 35000,
        balance: 35000,
      ),
      ledgerLine(
        id: lineC,
        reference: '2026-000004',
        date: '2026-12-10',
        journal: 'recovery',
        label: 'Frais de recouvrement, dossier RC-2026-0007',
        debit: 4500,
        balance: 39500,
      ),
    ],
  );
  final julien = ledgerGroup(
    {'id': otherPartyId, 'name': 'Julien Martin'},
    [
      ledgerLine(
        id: lineD,
        reference: '2026-000002',
        date: '2026-12-01',
        journal: 'rent',
        label: 'Loyer décembre 2026',
        debit: 50000,
        balance: 50000,
      ),
    ],
  );
  return ledgerEnvelope(receivable(), [
    if (!empty && party != otherPartyId) camille,
    if (!empty && party != partyId) julien,
  ]);
}

Map<String, Object?> chargesLedgerBody() =>
    ledgerEnvelope(accountRef(expensesId, '5000', 'Charges', 'expenses'), [
      ledgerGroup(null, [
        ledgerLine(
          id: lineE,
          reference: '2026-000005',
          date: '2026-12-14',
          journal: 'purchases',
          label: 'Plomberie Lecoq · Appartement T3',
          debit: 48000,
          balance: 48000,
        ),
      ]),
    ]);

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

Map<String, Object?> tenantsBody({bool empty = false}) => {
  'data': empty
      ? <Object?>[]
      : [
          {
            'party': {'id': partyId, 'name': 'Camille Hernandez'},
            'balance': money(39500),
            'lines': 3,
          },
          {
            'party': {'id': otherPartyId, 'name': 'Julien Martin'},
            'balance': money(50000),
            'lines': 1,
          },
        ],
  'meta': {
    'page': 1,
    'per_page': 25,
    'total': empty ? 0 : 2,
    'balance': money(empty ? 0 : 89500),
  },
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
  bool withExpenses = false;
  bool emptyLedger = false;
  bool namedTenants = false;
  bool noParties = false;
  ApiException? downloadFailure;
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
      if (downloadFailure case final error?) return error;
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
      return noAccounts
          ? {'data': <Object?>[]}
          : accountsBody(withExpenses: withExpenses);
    }
    if (path == '$base/ledger/summary') return summaryBody();
    if (path == '$base/ledger') {
      return call.query?['account'] == expensesId
          ? chargesLedgerBody()
          : ledgerBody(
              empty: emptyLedger,
              party: call.query?['party'] as String?,
            );
    }
    if (path == '$base/lines') {
      return linesBody(page: call.query?['page'] as int? ?? 1);
    }
    if (path == '$base/entries') return entriesBody();
    if (path == '$base/entries/$entryId') return {'data': entryJson()};
    if (path == '$base/entries/$reversalId') {
      return {'data': entryJson(id: reversalId, reversalOf: entryId)};
    }
    if (path == '$base/periods') return periodsBody();
    if (path == '$base/accounts/$receivableId/parties') {
      if (!namedTenants) return partiesBody();
      return call.query?['q'] == 'inconnu' || noParties
          ? tenantsBody(empty: true)
          : tenantsBody();
    }
    if (path == '$base/leases/$leaseId/movements') return movementsBody();
    return agencyApi(call);
  }
}
