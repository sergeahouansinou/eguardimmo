import 'package:dio/dio.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/utils/cursor_pages.dart';
import 'package:eguardimmo/features/agency/money/charges/common/models/charges_enums.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_input.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/models/expense_queries.dart';
import 'package:eguardimmo/features/agency/money/charges/expenses/services/expenses_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fakes.dart';
import '../regularization/regularization_fixtures.dart';
import 'expenses_fixtures.dart';

({FakeApiClient api, ExpensesApi server, ExpensesService service}) _setup([
  ExpensesApi? server,
]) {
  final backend = server ?? ExpensesApi();
  final api = FakeApiClient(backend.call);
  return (api: api, server: backend, service: ExpensesService(api));
}

ExpenseInput _input({ExpenseDocument? document}) => ExpenseInput(
  propertyId: propertyId,
  kind: ExpenseKind.payment,
  categoryTermId: categoryId,
  documentOn: DateTime(2026, 6, 15),
  serviceFrom: DateTime(2026, 6, 1),
  serviceToInclusive: DateTime(2026, 6, 30),
  totalGross: 150000,
  settlement: ExpenseSettlement.bank,
  document: document,
);

void main() {
  group('vue d’ensemble', () {
    test('GET avec les filtres serveur, une page', () async {
      final s = _setup();
      final overview = await s.service.overviewAll(
        agencyOrgId,
        const ExpensesQuery(tab: 'to_pay', propertyId: propertyId),
      );
      expect(overview.rows, hasLength(2));
      final call = s.api.calls.single;
      expect(call.method, 'GET');
      expect(call.path, '$chargesPath/expenses/overview');
      expect(call.query!['tab'], 'to_pay');
      expect(call.query!['property'], propertyId);
      expect(call.query!['page'], 1);
    });

    test('lit toutes les pages et cumule les lignes', () async {
      final server = ExpensesApi()
        ..script['GET /charges/expenses/overview'] = [
          expenseOverviewJson(page: 1, lastPage: 2, total: 3),
          expenseOverviewJson(
            rows: [expenseRowJson(id: cancelledExpenseId)],
            page: 2,
            lastPage: 2,
            total: 3,
          ),
        ];
      final s = _setup(server);
      final overview = await s.service.overviewAll(
        agencyOrgId,
        const ExpensesQuery(),
      );
      expect(overview.rows, hasLength(3));
      expect([for (final c in s.api.calls) c.query!['page']], [1, 2]);
    });

    test(
      'une panne en cours de lecture échoue, jamais une liste tronquée',
      () async {
        final server = ExpensesApi()
          ..script['GET /charges/expenses/overview'] = [
            expenseOverviewJson(page: 1, lastPage: 2, total: 3),
            refusal(503, 'unavailable', 'Service indisponible.'),
          ];
        final s = _setup(server);
        await expectLater(
          s.service.overviewAll(agencyOrgId, const ExpensesQuery()),
          throwsA(isA<ApiException>()),
        );
      },
    );

    test('au-delà du plafond de pages : échec explicite', () async {
      final server = ExpensesApi()
        ..script['GET /charges/expenses/overview'] = [
          for (var i = 0; i <= CursorPages.maxPages; i++)
            expenseOverviewJson(page: i + 1, lastPage: 99999, total: 999999),
        ];
      final s = _setup(server);
      await expectLater(
        s.service.overviewAll(agencyOrgId, const ExpensesQuery()),
        throwsA(isA<ListTruncatedException>()),
      );
    });
  });

  group('registre et fiche', () {
    test('registre : filtres serveur, borne haute exclue, curseur', () async {
      final s = _setup();
      final list = await s.service.register(
        agencyOrgId,
        RegisterQuery(
          status: ExpenseStatus.recorded,
          settlement: ExpenseSettlement.bank,
          propertyId: propertyId,
          from: DateTime(2026, 1, 1),
          toInclusive: DateTime(2026, 1, 31),
        ),
      );
      expect(list, hasLength(2));
      expect(s.api.calls.single.query, {
        'status': 'recorded',
        'settlement': 'bank',
        'property_id': propertyId,
        'from': '2026-01-01',
        'to': '2026-02-01',
        'per_page': 100,
      });
    });

    test('fiche : GET /expenses/{id}', () async {
      final s = _setup();
      final expense = await s.service.show(agencyOrgId, expenseId);
      expect(expense.id, expenseId);
      expect(s.api.calls.single.path, '$expensesPath/$expenseId');
    });

    test('identifiant non UUID refusé avant tout appel', () {
      final s = _setup();
      expect(
        () => s.service.show(agencyOrgId, '../organisations'),
        throwsA(anything),
      );
      expect(s.api.calls, isEmpty);
    });
  });

  group('écritures', () {
    test('saisie : POST JSON avec clé d’idempotence', () async {
      final s = _setup();
      final expense = await s.service.record(
        agencyOrgId,
        _input(),
        idempotencyKey: 'k-1',
      );
      expect(expense.id, newExpenseId);
      final call = s.api.calls.single;
      expect(call.method, 'POST');
      expect(call.path, expensesPath);
      expect(call.headers, {'Idempotency-Key': 'k-1'});
      expect((call.body! as Map)['service_to'], '2026-07-01');
    });

    test(
      'saisie avec photo : multipart, entiers en texte, fichier « document »',
      () async {
        final s = _setup();
        final document = ExpenseDocument.tryOf(pngHeader())!;
        await s.service.record(
          agencyOrgId,
          _input(document: document),
          idempotencyKey: 'k-2',
        );
        final form = s.api.calls.single.body! as FormData;
        expect(
          {for (final f in form.fields) f.key: f.value}['total_gross'],
          '150000',
        );
        expect(form.files.single.key, 'document');
        expect(form.files.single.value.filename, 'justificatif.png');
        expect(form.files.single.value.contentType.toString(), 'image/png');
      },
    );

    test('justificatif : POST multipart « file » sur /files', () async {
      final s = _setup();
      await s.service.attachFile(
        agencyOrgId,
        expenseId,
        ExpenseDocument.tryOf(pngHeader())!,
        idempotencyKey: 'k-3',
      );
      final call = s.api.calls.single;
      expect(call.path, '$expensesPath/$expenseId/files');
      expect(call.headers, {'Idempotency-Key': 'k-3'});
      expect((call.body! as FormData).files.single.key, 'file');
    });

    test(
      'validation et annulation : POST /approve et /cancel avec motif',
      () async {
        final s = _setup();
        await s.service.approve(agencyOrgId, expenseId, idempotencyKey: 'k-4');
        final cancelled = await s.service.cancel(
          agencyOrgId,
          expenseId,
          'Facture en double',
          idempotencyKey: 'k-5',
        );
        expect(cancelled.status, ExpenseStatus.cancelled);
        expect(
          [for (final c in s.api.calls) c.path],
          [
            '$expensesPath/$expenseId/approve',
            '$expensesPath/$expenseId/cancel',
          ],
        );
        expect(s.api.calls.last.body, {'reason': 'Facture en double'});
      },
    );
  });

  group('fichiers', () {
    test(
      'justificatif : téléchargement de la pièce par son identifiant',
      () async {
        final s = _setup();
        final file = await s.service.file(agencyOrgId, expenseId, fileId);
        expect(file.contentType, 'application/pdf');
        expect(
          s.api.calls.single.path,
          '$expensesPath/$expenseId/files/$fileId',
        );
      },
    );

    test('export CSV : période à borne haute exclue, bien facultatif', () async {
      final s = _setup();
      final file = await s.service.exportCsv(
        agencyOrgId,
        from: DateTime(2026, 1, 1),
        lastDay: DateTime(2026, 12, 31),
        propertyId: propertyId,
      );
      expect(String.fromCharCodes(file.bytes), contains('total_minor'));
      expect(
        s.api.calls.single.path,
        '$chargesPath/expenses.csv?from=2026-01-01&to=2027-01-01&property_id=$propertyId',
      );
      await s.service.exportCsv(
        agencyOrgId,
        from: DateTime(2026, 1, 1),
        lastDay: DateTime(2026, 1, 31),
      );
      expect(
        s.api.calls.last.path,
        '$chargesPath/expenses.csv?from=2026-01-01&to=2026-02-01',
      );
    });
  });
}
