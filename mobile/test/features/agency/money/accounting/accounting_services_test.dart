import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/agency/money/accounting/models/line_filters.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/accounting_export_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/accounting_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/lease_accounting_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/ledger_matching_service.dart';
import 'package:eguardimmo/features/agency/money/accounting/services/lines_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'accounting_fixtures.dart';

void main() {
  group('lectures', () {
    test('comptes, synthèse et grand livre : chemins et paramètres', () async {
      final api = FakeApiClient(AccountingApi().call);
      final service = AccountingService(api);
      await service.accounts(
        agencyOrgId,
        from: DateTime(2026),
        asOf: DateTime(2026, 12, 21),
      );
      await service.summary(agencyOrgId, currency: 'EUR');
      await service.ledger(
        agencyOrgId,
        account: receivableId,
        currency: 'EUR',
        from: DateTime(2026),
        to: DateTime(2026, 12, 21),
        party: partyId,
      );
      expect(api.calls[0].path, '$base/accounts');
      expect(api.calls[0].query, {'as_of': '2026-12-21', 'from': '2026-01-01'});
      expect(api.calls[1].path, '$base/ledger/summary');
      expect(api.calls[1].query, {'currency': 'EUR'});
      expect(api.calls[2].path, '$base/ledger');
      expect(api.calls[2].query, {
        'account': receivableId,
        'currency': 'EUR',
        'from': '2026-01-01',
        'to': '2026-12-21',
        'party': partyId,
      });
    });

    test('tiers du compte : recherche rognée envoyée au serveur', () async {
      final api = FakeApiClient(AccountingApi().call);
      await AccountingService(api).parties(
        agencyOrgId,
        account: receivableId,
        currency: 'EUR',
        query: '  Camille ',
      );
      expect(api.calls.single.path, '$base/accounts/$receivableId/parties');
      expect(api.calls.single.query, {
        'currency': 'EUR',
        'page': 1,
        'per_page': 25,
        'q': 'Camille',
      });
    });

    test('lignes : filtres du serveur et page demandée', () async {
      final api = FakeApiClient(AccountingApi().call);
      final page = await AccountingService(api).lines(
        agencyOrgId,
        const LineFilters(currency: 'EUR', lettering: Lettering.open),
        page: 2,
        perPage: 100,
      );
      expect(api.calls.single.path, '$base/lines');
      expect(api.calls.single.query, {
        'currency': 'EUR',
        'page': 2,
        'per_page': 100,
        'lettering': 'open',
      });
      expect(page.lines, hasLength(3));
    });

    test('écritures : curseur, journal et période', () async {
      final api = FakeApiClient(AccountingApi().call);
      final page = await AccountingService(api).entries(
        agencyOrgId,
        journal: 'rent',
        from: DateTime(2026),
        to: DateTime(2026, 6, 30),
        cursor: 'abc',
      );
      expect(api.calls.single.path, '$base/entries');
      expect(api.calls.single.query?['cursor'], 'abc');
      expect(api.calls.single.query?['journal'], 'rent');
      expect(api.calls.single.query?['from'], '2026-01-01');
      expect(page.items, hasLength(1));
      expect(page.nextCursor, isNull);
    });

    test('identifiant invalide refusé avant tout appel', () {
      final api = FakeApiClient(AccountingApi().call);
      expect(
        () => AccountingService(api).entry(agencyOrgId, '../secret'),
        throwsA(isA<Object>()),
      );
      expect(api.calls, isEmpty);
    });

    test('situation du bail : période, sens et lettrage', () async {
      final api = FakeApiClient(AccountingApi().call);
      await LeaseAccountingService(api).movements(
        agencyOrgId,
        leaseId,
        currency: 'EUR',
        from: DateTime(2026),
        to: DateTime(2026, 12, 21),
        side: SideFilter.debit,
        lettering: Lettering.matched,
        query: 'loyer',
      );
      expect(api.calls.single.path, '$base/leases/$leaseId/movements');
      expect(api.calls.single.query, {
        'currency': 'EUR',
        'from': '2026-01-01',
        'to': '2026-12-21',
        'page': 1,
        'per_page': 25,
        'movement': 'debit',
        'lettering': 'matched',
        'q': 'loyer',
      });
    });

    test('périodes : liste du serveur', () async {
      final api = FakeApiClient(AccountingApi().call);
      final periods = await AccountingService(api).periods(agencyOrgId);
      expect(api.calls.single.path, '$base/periods');
      expect(periods.single.month, 10);
    });

    test('refus de droit : l’exception du serveur remonte', () async {
      final api = FakeApiClient(
        (call) => problem(403, 'role_forbidden', 'Rôle insuffisant'),
      );
      await expectLater(
        AccountingService(api).accounts(agencyOrgId),
        throwsA(
          isA<ApiException>().having((e) => e.isForbidden, 'interdit', true),
        ),
      );
    });
  });

  group('lettrage', () {
    test('création : identifiants des lignes et clé d’idempotence', () async {
      final api = FakeApiClient(AccountingApi().call);
      final match = await LedgerMatchingService(api)
          .match(agencyOrgId, [lineA, lineB], idempotencyKey: 'cle-1');
      final call = api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, '$base/ledger/matches');
      expect(call.body, {
        'line_ids': [lineA, lineB],
      });
      expect(call.headers, {'Idempotency-Key': 'cle-1'});
      expect(match.code, 'A0002');
    });

    test('suppression : DELETE sur le lettrage', () async {
      final api = FakeApiClient(AccountingApi().call);
      await LedgerMatchingService(api).unmatch(agencyOrgId, matchId);
      expect(api.calls.single.method, 'DELETE');
      expect(api.calls.single.path, '$base/ledger/matches/$matchId');
    });
  });

  group('exports serveur', () {
    test('grand livre PDF : chemin, filtres et type accepté', () async {
      final api = FakeApiClient(AccountingApi().call);
      final file = await AccountingExportService(api).ledger(
        agencyOrgId,
        format: ExportFormat.pdf,
        account: receivableId,
        currency: 'EUR',
        from: DateTime(2026),
        to: DateTime(2026, 12, 21),
        party: partyId,
      );
      final call = api.calls.single;
      final uri = Uri.parse(call.path);
      expect(uri.path, '$base/ledger/export');
      expect(uri.queryParameters, {
        'account': receivableId,
        'currency': 'EUR',
        'from': '2026-01-01',
        'to': '2026-12-21',
        'party': partyId,
        'format': 'pdf',
      });
      expect(call.body, {'application/pdf'});
      expect(file.contentType, 'application/pdf');
    });

    test('balance CSV et situation du bail : routes dédiées', () async {
      final api = FakeApiClient(AccountingApi().call);
      final service = AccountingExportService(api);
      await service.trialBalance(
        agencyOrgId,
        format: ExportFormat.csv,
        currency: 'EUR',
        from: DateTime(2026),
        to: DateTime(2026, 12, 21),
      );
      await service.leaseStatement(
        agencyOrgId,
        leaseId,
        format: ExportFormat.csv,
        currency: 'EUR',
        from: DateTime(2026),
        to: DateTime(2026, 12, 21),
      );
      expect(Uri.parse(api.calls[0].path).path, '$base/accounts/export');
      expect(
        Uri.parse(api.calls[1].path).path,
        '$base/leases/$leaseId/statement/export',
      );
      expect(Uri.parse(api.calls[1].path).queryParameters['format'], 'csv');
      expect(api.calls[1].body, {'text/csv'});
    });

    test('export refusé : 422 période trop longue remonte tel quel', () async {
      final api = FakeApiClient(
        (call) => problem(
          422,
          'accounting_export_period_too_long',
          'Période trop longue',
        ),
      );
      await expectLater(
        AccountingExportService(api).trialBalance(
          agencyOrgId,
          format: ExportFormat.pdf,
          currency: 'EUR',
          from: DateTime(2020),
          to: DateTime(2026),
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'accounting_export_period_too_long',
          ),
        ),
      );
    });
  });

  group('CSV des lignes', () {
    test('rassemble les pages et signale la troncature', () async {
      final api = FakeApiClient((call) {
        final page = call.query!['page']! as int;
        return linesBody(total: 450, page: page);
      });
      final collected = await LinesExportService(AccountingService(api))
          .collect(agencyOrgId, const LineFilters(currency: 'EUR'));
      expect(api.calls.length, LinesExportService.maxPages);
      expect(api.calls.first.query?['per_page'], 100);
      expect(collected.lines, hasLength(150));
      expect(collected.total, 450);
      expect(collected.truncated, isTrue);
    });

    test('tout tient en une page : pas de troncature', () async {
      final api = FakeApiClient(AccountingApi().call);
      final collected = await LinesExportService(AccountingService(api))
          .collect(agencyOrgId, const LineFilters(currency: 'EUR'));
      expect(api.calls, hasLength(1));
      expect(collected.truncated, isFalse);
    });
  });
}
