import 'dart:async';

import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_enums.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_overview.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_query.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/payment_credit_input.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_lookup_service.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_service.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/invoice_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/invoices_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'invoicing_fixtures.dart';

({FakeApiClient api, InvoicingService service, InvoicingLookupService lookup})
_server(InvoicingApi server) {
  final api = FakeApiClient(server.call);
  return (
    api: api,
    service: InvoicingService(api),
    lookup: InvoicingLookupService(api),
  );
}

List<RecordedCall> _posts(FakeApiClient api) =>
    api.calls.where((c) => c.method == 'POST').toList();

void main() {
  group('liste', () {
    test('charge, puis change de statut, de période et de recherche', () async {
      final s = _server(InvoicingApi());
      final model = InvoicesViewModel(s.service, agencyOrgId);
      await model.load();
      expect(model.state.dataOrNull?.rows, hasLength(1));
      await model.selectScope(InvoiceScope.paid);
      await model.search('F-2026');
      await model.setPeriod(
        InvoicePeriod(from: DateTime(2026, 12), to: DateTime(2026, 12, 31)),
      );
      final queries = [for (final call in s.api.calls) call.query!];
      expect(queries.map((q) => q['tab']), ['all', 'paid', 'paid', 'paid']);
      expect(queries.last['q'], 'F-2026');
      expect(queries.last['from'], '2026-12-01');
    });

    test('liste vide : chargée, sans ligne', () async {
      final server = InvoicingApi()..rows = [];
      final model = InvoicesViewModel(
        _server(server).service,
        agencyOrgId,
        scope: InvoiceScope.creditNote,
      );
      await model.load();
      expect(model.state.dataOrNull?.rows, isEmpty);
    });

    test('403 agence seulement : message clair, sans renvoi au site', () async {
      final api = FakeApiClient(
        (call) => problem(
          403,
          'invoicing_agency_only',
          'Fonction réservée aux agences.',
        ),
      );
      final model = InvoicesViewModel(InvoicingService(api), agencyOrgId);
      await model.load();
      final failed = model.state as Failed<InvoiceOverview>;
      expect(failed.message, isNotEmpty);
      expect(failed.message.toLowerCase(), isNot(contains('site')));
    });

    test('panne réseau : état d’erreur, pas de liste vide', () async {
      final api = FakeApiClient((call) => networkFailure());
      final model = InvoicesViewModel(InvoicingService(api), agencyOrgId);
      await model.load();
      expect(model.state, isA<Failed<InvoiceOverview>>());
    });
  });

  group('fiche', () {
    InvoicingApi sentInvoice() =>
        InvoicingApi(onWrite: (call) => <String, Object?>{});

    test('charge la facture, le destinataire et ses avoirs', () async {
      final s = _server(sentInvoice());
      final model = InvoiceDetailViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      final file = model.state.dataOrNull!;
      expect(file.invoice.number, 'F-2026-0001');
      expect(file.recipient?.email, 'camille@example.test');
      expect(file.creditNotes, isEmpty);
    });

    test('un brouillon ne cherche pas d’avoirs', () async {
      final server = InvoicingApi()
        ..invoice = invoiceJson(
          status: 'draft',
          number: null,
          outstanding: null,
          payments: [],
        );
      final s = _server(server);
      await InvoiceDetailViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        invoiceId,
      ).load();
      expect(s.api.calls.map((c) => c.path), isNot(contains('$base/invoices')));
    });

    test('destinataire introuvable : la fiche reste affichée', () async {
      final api = FakeApiClient((call) {
        if (call.path == '$base/parties/$partyId') {
          return problem(404, 'not_found', 'Introuvable.');
        }
        return InvoicingApi().call(call);
      });
      final model = InvoiceDetailViewModel(
        InvoicingService(api),
        InvoicingLookupService(api),
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      expect(model.state.dataOrNull?.recipient, isNull);
      expect(model.state.dataOrNull?.invoice.id, invoiceId);
    });

    test(
      'règlement : écriture, puis relecture de la fiche du serveur',
      () async {
        final server = sentInvoice();
        final s = _server(server);
        final model = InvoiceDetailViewModel(
          s.service,
          s.lookup,
          agencyOrgId,
          invoiceId,
        );
        await model.load();
        server.invoice = invoiceJson(outstanding: 0, status: 'paid');
        final result = await model.recordPayment(
          PaymentInput(
            amount: 14000,
            method: PaymentMethod.cash,
            paidOn: DateTime(2026, 12, 20),
          ),
        );
        expect(result, isA<WriteDone>());
        expect(_posts(s.api), hasLength(1));
        expect(model.state.dataOrNull?.invoice.outstanding?.minor, 0);
      },
    );

    test('refus 422 : message du serveur et erreurs de champ', () async {
      final api = FakeApiClient((call) {
        if (call.method == 'POST') {
          return problem(
            422,
            'invoice_payment_exceeds_outstanding',
            'Le règlement dépasse le reste dû.',
            fieldErrors: {
              'amount': ['Le règlement dépasse le reste dû.'],
            },
          );
        }
        return InvoicingApi().call(call);
      });
      final model = InvoiceDetailViewModel(
        InvoicingService(api),
        InvoicingLookupService(api),
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      final result = await model.recordPayment(
        PaymentInput(
          amount: 99999,
          method: PaymentMethod.cash,
          paidOn: DateTime(2026, 12, 20),
        ),
      );
      expect(result, isA<WriteRefused>());
      final refused = result as WriteRefused;
      expect(refused.status, 422);
      expect(refused.fieldErrors['amount'], isNotEmpty);
    });

    test('envoi limité : 429 expliqué avec le délai', () async {
      final api = FakeApiClient((call) {
        if (call.method == 'POST') {
          return const ApiException(
            statusCode: 429,
            message: 'Trop de requêtes.',
            code: 'too_many_requests',
            retryAfterSeconds: 30,
          );
        }
        return InvoicingApi().call(call);
      });
      final model = InvoiceDetailViewModel(
        InvoicingService(api),
        InvoicingLookupService(api),
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      final result = await model.send() as WriteRefused;
      expect(result.status, 429);
      expect(result.message, contains('30'));
    });

    test('double soumission : une seule écriture', () async {
      final gate = Completer<void>();
      final api = FakeApiClient((call) {
        if (call.method == 'POST') return null;
        return InvoicingApi().call(call);
      });
      final slow = _SlowApi(api, gate.future);
      final model = InvoiceDetailViewModel(
        InvoicingService(slow),
        InvoicingLookupService(slow),
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      final first = model.issue();
      final second = await model.issue();
      expect(second, isA<WriteIgnored>());
      gate.complete();
      expect(await first, isA<WriteDone>());
      expect(_posts(api), hasLength(1));
    });

    test('la même demande après une panne réseau garde sa clé', () async {
      var fail = true;
      final api = FakeApiClient((call) {
        if (call.method == 'POST') {
          if (fail) {
            fail = false;
            return networkFailure();
          }
          return <String, Object?>{};
        }
        return InvoicingApi().call(call);
      });
      final model = InvoiceDetailViewModel(
        InvoicingService(api),
        InvoicingLookupService(api),
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      expect(await model.send(), isA<WriteRefused>());
      expect(await model.send(), isA<WriteDone>());
      final keys = [
        for (final call in _posts(api)) call.headers!['Idempotency-Key'],
      ];
      expect(keys, hasLength(2));
      expect(keys.first, keys.last);
    });
  });
}

class _SlowApi(final FakeApiClient inner, final Future<void> gate)
    extends FakeApiClient {
  this : super(inner.handler);

  @override
  Future<Object?> post(
    String path, {
    Object? body,
    bool authenticated = true,
    Map<String, String>? headers,
  }) async {
    await gate;
    return inner.post(
      path,
      body: body,
      authenticated: authenticated,
      headers: headers,
    );
  }
}
