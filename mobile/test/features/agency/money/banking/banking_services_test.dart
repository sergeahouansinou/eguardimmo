import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_account.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_enums.dart';
import 'package:eguardimmo/features/agency/money/banking/models/bank_rule.dart';
import 'package:eguardimmo/features/agency/money/banking/models/csv_profile.dart';
import 'package:eguardimmo/features/agency/money/banking/models/line_filter.dart';
import 'package:eguardimmo/features/agency/money/banking/online/models/online_payment.dart';
import 'package:eguardimmo/features/agency/money/banking/online/services/online_payments_service.dart';
import 'package:eguardimmo/features/agency/money/banking/services/banking_service.dart';
import 'package:eguardimmo/features/agency/money/banking/services/reconciliation_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'banking_fixtures.dart';

final _draft = BankAccountDraft(
  ledgerRole: LedgerRole.trustBank,
  label: ' Mandants ',
  bankName: '',
  holderName: 'Agence Rhône Immo',
  identifierKind: IdentifierKind.iban,
  identifier: ' FR7630006000011234567890189 ',
  country: 'fr',
  reconciliationFrom: DateTime(2026, 1, 5),
  openingBalance: -1250,
  csvProfile: CsvProfile.fromJson(csvProfileJson()),
);

FakeApiClient _api([BankingApi? server]) {
  final api = server ?? BankingApi(onWrite: _answer);
  return FakeApiClient(api.call);
}

Object? _answer(RecordedCall call) => switch (call.path.split('/').last) {
  'accounts' || 'replace' || 'close' => {'data': accountJson()},
  'statements' => {
    'data': statementJson(),
    'meta': {
      'rejected': [
        {'line': 3, 'code': 'invalid_date'},
      ],
    },
  },
  'preview' => {'data': previewJson()},
  'accept' => {
    'data': {
      'accepted': [
        {'suggestion_id': suggestionId, 'match_id': matchId},
      ],
      'skipped': [
        {'suggestion_id': 'autre', 'reason': 'bank_line_stale'},
      ],
      'replayed': false,
    },
  },
  'undo' || 'match' || 'settle' => {'data': matchJson()},
  'ignore' || 'restore' => {'data': lineJson(state: 'ignored')},
  'validate' => {'data': reconciliationJson(status: 'validated')},
  'void' => {'data': statementJson()},
  'reconciliations' => {'data': reconciliationJson()},
  'rules' => {'data': ruleJson()},
  _ when call.path.contains('/rules/') => {'data': ruleJson()},
  _ when call.path.endsWith('/payments/account') => paymentAccountJson(
    url: 'https://connect.stripe.com/setup/e/abc',
  ),
  _ => {'data': accountJson()},
};

void main() {
  group('comptes', () {
    test('liste, fiche, synthèse et compteurs sur les bons chemins', () async {
      final api = _api();
      final service = BankingService(api);
      expect(await service.accounts(agencyOrgId), hasLength(2));
      await service.account(agencyOrgId, accountId);
      await service.overview(agencyOrgId, accountId: accountId);
      await service.counts(agencyOrgId);
      expect(await service.currency(agencyOrgId), 'EUR');
      expect(api.calls.map((c) => c.path), [
        '$bankingBase/accounts',
        '$bankingBase/accounts/$accountId',
        '$bankingBase/overview',
        '$bankingBase/counts',
        '/org/$agencyOrgId',
      ]);
      expect(api.calls[2].query, {'account_id': accountId});
    });

    test('création : corps nettoyé et clé d’idempotence', () async {
      final api = _api();
      await BankingService(api)
          .createAccount(agencyOrgId, _draft, idempotencyKey: 'cle-creation-1');
      final call = api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$bankingBase/accounts');
      expect(call.headers, {'Idempotency-Key': 'cle-creation-1'});
      final body = call.body! as Map<String, Object?>;
      expect(body['ledger_role'], 'trust_bank');
      expect(body['label'], 'Mandants');
      expect(body['bank_name'], isNull);
      expect(body['identifier'], 'FR7630006000011234567890189');
      expect(body['country'], 'FR');
      expect(body['reconciliation_from'], '2026-01-05');
      expect(body['opening_bank_balance'], -1250);
      expect((body['csv_profile']! as Map)['delimiter'], ';');
    });

    test('modification : libellé et profil seulement, en PATCH', () async {
      final api = _api();
      await BankingService(api).updateAccount(
        agencyOrgId,
        accountId,
        label: ' Nouveau nom ',
        csvProfile: null,
      );
      final call = api.calls.single;
      expect(call.method, 'PATCH');
      expect(call.path, '$bankingBase/accounts/$accountId');
      expect(call.body, {'label': 'Nouveau nom', 'csv_profile': null});
    });

    test('remplacement : pas de rôle dans le corps, clé envoyée', () async {
      final api = _api();
      await BankingService(api).replaceAccount(
        agencyOrgId,
        accountId,
        _draft,
        idempotencyKey: 'cle-remplace-1',
      );
      final call = api.calls.single;
      expect(call.path, '$bankingBase/accounts/$accountId/replace');
      expect((call.body! as Map).containsKey('ledger_role'), isFalse);
      expect(call.headers, {'Idempotency-Key': 'cle-remplace-1'});
    });

    test('clôture', () async {
      final api = _api();
      await BankingService(api).closeAccount(agencyOrgId, accountId);
      expect(api.calls.single.path, '$bankingBase/accounts/$accountId/close');
    });

    test('un identifiant non UUID dans le chemin est refusé', () {
      expect(
        () => BankingService(_api()).account(agencyOrgId, '../autre'),
        throwsA(anything),
      );
    });
  });

  group('relevés', () {
    test('liste filtrée par compte, fiche, annulation avec motif', () async {
      final api = _api();
      final service = BankingService(api);
      await service.statements(agencyOrgId, accountId: accountId);
      await service.voidStatement(agencyOrgId, statementId, ' Mauvais compte ');
      expect(api.calls.first.query, {'per_page': 100, 'account_id': accountId});
      expect(api.calls.last.path, '$bankingBase/statements/$statementId/void');
      expect(api.calls.last.body, {'reason': 'Mauvais compte'});
      expect(
        service.statementFilePath(agencyOrgId, statementId),
        '$bankingBase/statements/$statementId/file',
      );
    });

    test('aperçu : fichier multipart, aucun profil envoyé', () async {
      final api = _api();
      await BankingService(api).previewStatement(
        agencyOrgId,
        accountId,
        bytes: Uint8List.fromList('a;b'.codeUnits),
        fileName: 'releve.csv',
        format: StatementFormat.csv,
      );
      final call = api.calls.single;
      expect(call.path, '$bankingBase/accounts/$accountId/statements/preview');
      final form = call.body! as FormData;
      expect({for (final f in form.fields) f.key: f.value}, {'format': 'csv'});
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'releve.csv');
    });

    test('import : clé d’idempotence et lignes refusées lues', () async {
      final api = _api();
      final result = await BankingService(api).importStatement(
        agencyOrgId,
        accountId,
        bytes: Uint8List.fromList('a;b'.codeUnits),
        fileName: 'releve.xml',
        format: StatementFormat.camt053,
        idempotencyKey: 'cle-import-001',
      );
      final call = api.calls.single;
      expect(call.path, '$bankingBase/accounts/$accountId/statements');
      expect(call.headers, {'Idempotency-Key': 'cle-import-001'});
      expect(result.rejected.single.code, 'invalid_date');
      expect(result.statement.id, statementId);
    });
  });

  group('rapprochement', () {
    test('lignes : filtre envoyé au serveur', () async {
      final api = _api();
      await ReconciliationService(api).lines(
        agencyOrgId,
        filter: const LineFilter(
          tab: LineTab.matched,
          direction: Direction.debit,
        ),
        today: DateTime(2026, 12, 21),
      );
      expect(api.calls.single.path, '$bankingBase/lines');
      expect(api.calls.single.query, {
        'per_page': 100,
        'state': 'matched',
        'direction': 'debit',
      });
    });

    test('écritures candidates : côté inversé et montant filtré', () async {
      final api = _api();
      await ReconciliationService(api).bookLines(
        agencyOrgId,
        accountId: accountId,
        side: Direction.credit,
        amount: 35000,
      );
      final query = api.calls.single.query!;
      expect(api.calls.single.path, '$bankingBase/book-lines');
      expect(query['account_id'], accountId);
      expect(query['side'], 'debit');
      expect(query['amount'], 35000);
    });

    test('association : écritures, verrou et clé', () async {
      final api = _api();
      await ReconciliationService(api).matchLine(
        agencyOrgId,
        lineId,
        journalLineIds: [journalLineId],
        lockVersion: 3,
        idempotencyKey: 'cle-match-0001',
      );
      final call = api.calls.single;
      expect(call.path, '$bankingBase/lines/$lineId/match');
      expect(call.headers, {'Idempotency-Key': 'cle-match-0001'});
      expect(call.body, {
        'journal_line_ids': [journalLineId],
        'lock_version': 3,
      });
    });

    test('frais bancaires, ignorer, restaurer, annuler', () async {
      final api = _api();
      final service = ReconciliationService(api);
      await service.settleBankCharges(
        agencyOrgId,
        lineId,
        lockVersion: 3,
        idempotencyKey: 'cle-settle-001',
      );
      await service.ignoreLine(
        agencyOrgId,
        lineId,
        reason: IgnoreReason.bankError,
        lockVersion: 4,
      );
      await service.restoreLine(agencyOrgId, lineId, lockVersion: 5);
      await service.undoMatch(agencyOrgId, matchId, ' Erreur ');
      expect(api.calls.map((c) => c.body), [
        {'action': 'bank_charges', 'lock_version': 3},
        {'reason': 'bank_error', 'lock_version': 4},
        {'lock_version': 5},
        {'reason': 'Erreur'},
      ]);
      expect(api.calls.last.path, '$bankingBase/matches/$matchId/undo');
    });

    test('acceptation en lot : comptes lus, clé envoyée', () async {
      final api = _api();
      final result = await ReconciliationService(api).acceptSuggestions(
        agencyOrgId,
        [suggestionId],
        idempotencyKey: 'cle-accept-01',
      );
      expect(result, (accepted: 1, skipped: 1));
      expect(api.calls.single.body, {
        'suggestion_ids': [suggestionId],
      });
      expect(api.calls.single.headers, {'Idempotency-Key': 'cle-accept-01'});
    });

    test('état : construction multipart puis validation', () async {
      final api = _api();
      final service = ReconciliationService(api);
      await service.buildReconciliation(
        agencyOrgId,
        accountId: accountId,
        month: '2026-11',
        bankBalance: 482050,
        proof: (bytes: Uint8List.fromList([1, 2, 3]), name: 'preuve.jpg'),
        idempotencyKey: 'cle-build-001',
      );
      await service.validateReconciliation(
        agencyOrgId,
        reconciliationId,
        idempotencyKey: 'cle-valide-01',
      );
      final form = api.calls.first.body! as FormData;
      expect(
        {for (final f in form.fields) f.key: f.value},
        {
          'bank_account_id': accountId,
          'month': '2026-11',
          'bank_balance': '482050',
        },
      );
      expect(form.files.single.key, 'proof');
      expect(api.calls.first.headers, {'Idempotency-Key': 'cle-build-001'});
      expect(
        api.calls.last.path,
        '$bankingBase/reconciliations/$reconciliationId/validate',
      );
      expect(
        service.proofPath(agencyOrgId, reconciliationId),
        '$bankingBase/reconciliations/$reconciliationId/proof',
      );
    });

    test('règles : création puis modification avec verrou', () async {
      final api = _api();
      final service = ReconciliationService(api);
      const draft = BankRuleDraft(
        name: 'Frais',
        action: RuleAction.suggestBankCharges,
        strong: true,
        active: true,
        labelContains: 'FRAIS',
      );
      await service.createRule(agencyOrgId, draft);
      await service.updateRule(agencyOrgId, ruleId, draft, lockVersion: 2);
      expect(api.calls.first.method, 'POST');
      expect(api.calls.last.method, 'PUT');
      expect(api.calls.last.path, '$bankingBase/rules/$ruleId');
      expect((api.calls.last.body! as Map)['lock_version'], 2);
    });
  });

  group('paiements en ligne', () {
    test('page : onglet, pagination et recherche côté serveur', () async {
      final api = _api();
      await OnlinePaymentsService(
        api,
      ).page(agencyOrgId, tab: OnlineTab.failed, page: 2, query: ' Hernandez ');
      expect(
        api.calls.single.path,
        '/org/$agencyOrgId/online-payments/overview',
      );
      expect(api.calls.single.query, {
        'tab': 'failed',
        'page': 2,
        'per_page': 100,
        'q': 'Hernandez',
      });
    });

    test('compte : lecture puis ouverture', () async {
      final api = _api();
      final service = OnlinePaymentsService(api);
      expect((await service.account(agencyOrgId)).account?.ready, isTrue);
      final started = await service.onboard(agencyOrgId);
      expect(started.onboardingUrl, 'https://connect.stripe.com/setup/e/abc');
      expect(api.calls.last.method, 'POST');
      expect(api.calls.last.path, '/org/$agencyOrgId/payments/account');
    });
  });
}
