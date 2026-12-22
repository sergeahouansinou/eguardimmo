import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/draft_input.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_enums.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_query.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/payment_credit_input.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_lookup_service.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'invoicing_fixtures.dart';

({FakeApiClient api, InvoicingService service}) _server(InvoicingApi server) {
  final api = FakeApiClient(server.call);
  return (api: api, service: InvoicingService(api));
}

const _key = 'cle-1';

void main() {
  group('lectures', () {
    test('aperçu : filtres serveur et pagination par 100', () async {
      final s = _server(InvoicingApi());
      final overview = await s.service.overview(
        agencyOrgId,
        const InvoiceQuery(scope: InvoiceScope.overdue, search: 'F-2026'),
      );
      expect(overview.rows, hasLength(1));
      final call = s.api.calls.single;
      expect(call.path, '$base/invoices/overview');
      expect(call.query, {
        'tab': 'overdue',
        'q': 'F-2026',
        'page': 1,
        'per_page': 100,
      });
    });

    test('aperçu : charge toutes les pages', () async {
      final pages = <int>[];
      final api = FakeApiClient((call) {
        final page = call.query!['page']! as int;
        pages.add(page);
        return overviewJson(
          [rowJson(id: '01a24d30-0000-7000-8000-00000000010$page')],
          lastPage: 3,
          page: page,
        );
      });
      final overview = await InvoicingService(api)
          .overview(agencyOrgId, const InvoiceQuery());
      expect(pages, [1, 2, 3]);
      expect(overview.rows, hasLength(3));
    });

    test('aperçu : trop de pages, message sans renvoi au site', () async {
      final api = FakeApiClient(
        (call) => overviewJson([rowJson()], lastPage: 11),
      );
      await expectLater(
        InvoicingService(api).overview(agencyOrgId, const InvoiceQuery()),
        throwsA(
          predicate(
            (error) =>
                error.toString().contains('affinez') &&
                !error.toString().toLowerCase().contains('site'),
          ),
        ),
      );
    });

    test('fiche et PDF seul', () async {
      final s = _server(InvoicingApi());
      final invoice = await s.service.invoice(agencyOrgId, invoiceId);
      expect(invoice.number, 'F-2026-0001');
      final file = await s.service.pdf(agencyOrgId, invoiceId);
      expect(file.contentType, 'application/pdf');
      final download = s.api.calls.last;
      expect(download.path, '$base/invoices/$invoiceId/pdf');
      expect(download.body, ApiClient.pdfContentTypes);
    });

    test('avoirs d’une facture : filtrés sur la facture d’origine', () async {
      final noteJson = invoiceJson(
        id: creditNoteId,
        kind: 'credit_note',
        number: 'AV-2026-0001',
        creditedInvoiceId: invoiceId,
        payments: [],
      );
      final server = InvoicingApi()
        ..creditNotes = [
          {
            ...rowJson(id: creditNoteId, kind: 'credit_note'),
            'credited_invoice_id': invoiceId,
          },
          {
            ...rowJson(id: '01a24d30-0000-7000-8000-000000000009'),
            'credited_invoice_id': '01a24d30-0000-7000-8000-000000000008',
          },
          {
            ...rowJson(
              id: '01a24d30-0000-7000-8000-000000000010',
              status: 'draft',
            ),
            'credited_invoice_id': invoiceId,
          },
        ];
      final api = FakeApiClient(
        (call) => call.path == '$base/invoices/$creditNoteId'
            ? {'data': noteJson}
            : server.call(call),
      );
      final service = InvoicingService(api);
      final notes = await service.creditNotesOf(
        agencyOrgId,
        await service.invoice(agencyOrgId, invoiceId),
      );
      expect(notes.map((n) => n.id), [creditNoteId]);
      final list = api.calls.firstWhere((c) => c.path == '$base/invoices');
      expect(list.query!['kind'], 'credit_note');
      expect(list.query!['party'], partyId);
    });

    test('registre des avoirs : motif, facture d’origine et total', () async {
      final server = InvoicingApi()
        ..creditRows = [
          rowJson(
            id: creditNoteId,
            kind: 'credit_note',
            number: 'AV-2026-0001',
            state: 'credit_note',
            gross: 9000,
            outstanding: null,
          ),
        ]
        ..creditNotes = [
          {
            ...rowJson(id: creditNoteId, kind: 'credit_note'),
            'credited_invoice_id': invoiceId,
            'credit_reason': 'Remise commerciale',
          },
        ];
      final s = _server(server);
      final register = await s.service.creditNotes(agencyOrgId);
      final entry = register.entries.single;
      expect(entry.reason, 'Remise commerciale');
      expect(entry.origin.title, 'F-2026-0001');
      expect(entry.isFull, isFalse);
      expect(s.api.calls.first.query, containsPair('state', 'credit_note'));
      final list = s.api.calls.firstWhere((c) => c.path == '$base/invoices');
      expect(list.query!['kind'], 'credit_note');
    });

    test(
      'registre des avoirs : avoir absent de la liste, erreur nette',
      () async {
        final server = InvoicingApi()
          ..creditRows = [
            rowJson(
              id: creditNoteId,
              kind: 'credit_note',
              state: 'credit_note',
            ),
          ];
        await expectLater(
          _server(server).service.creditNotes(agencyOrgId),
          throwsFormatException,
        );
      },
    );

    test('référentiels et destinataires', () async {
      final api = FakeApiClient(InvoicingApi().call);
      final lookup = InvoicingLookupService(api);
      expect(await lookup.itemTerms(agencyOrgId), hasLength(1));
      expect(await lookup.taxRates(agencyOrgId), hasLength(2));
      expect(
        (await lookup.searchParties(agencyOrgId, ' Cam ')).single.name,
        'Camille Hernandez',
      );
      expect(api.calls.last.query, {'per_page': 20, 'q': 'Cam'});
      expect(
        (await lookup.party(agencyOrgId, partyId)).email,
        'camille@example.test',
      );
    });
  });

  group('écritures', () {
    test(
      'création : clé en en-tête et dans le corps, rien de calculé',
      () async {
        final s = _server(
          InvoicingApi(
            onWrite: (call) => {'data': invoiceJson(status: 'draft')},
          ),
        );
        await s.service.createDraft(
          agencyOrgId,
          const DraftInput(
            recipientPartyId: partyId,
            lines: [
              DraftLineInput(
                itemTermId: termId,
                description: 'Honoraires',
                quantityMilli: 1000,
                unitPrice: 20000,
                taxCategory: TaxCategory.standard,
                taxRateKey: 'fr_vat_normal',
              ),
            ],
          ),
          idempotencyKey: _key,
        );
        final call = s.api.calls.single;
        expect(call.method, 'POST');
        expect(call.path, '$base/invoices');
        expect(call.headers, {'Idempotency-Key': _key});
        final body = call.body! as Map<String, Object?>;
        expect(body['idempotency_key'], _key);
        expect(body['recipient_party_id'], partyId);
        expect(body.keys, isNot(contains('total_gross')));
      },
    );

    test(
      'modification : PATCH avec lock_version, sans clé dans le corps',
      () async {
        final s = _server(
          InvoicingApi(
            onWrite: (call) => {'data': invoiceJson(status: 'draft')},
          ),
        );
        final draft = (await s.service.createDraft(
          agencyOrgId,
          const DraftInput(recipientPartyId: partyId, lines: []),
          idempotencyKey: _key,
        ));
        await s.service.updateDraft(
          agencyOrgId,
          draft,
          const DraftInput(recipientPartyId: partyId, lines: []),
          idempotencyKey: 'cle-2',
        );
        final call = s.api.calls.last;
        expect(call.method, 'PATCH');
        expect(call.path, '$base/invoices/$invoiceId');
        final body = call.body! as Map<String, Object?>;
        expect(body['lock_version'], draft.lockVersion);
        expect(body.keys, isNot(contains('idempotency_key')));
        expect(call.headers, {'Idempotency-Key': 'cle-2'});
      },
    );

    test('abandon, émission et envoi : POST sans corps', () async {
      final s = _server(
        InvoicingApi(
          onWrite: (call) => call.path.endsWith('/issue')
              ? {'data': invoiceJson()}
              : <String, Object?>{},
        ),
      );
      await s.service.discard(agencyOrgId, invoiceId, idempotencyKey: _key);
      final issued = await s.service.issue(
        agencyOrgId,
        invoiceId,
        idempotencyKey: _key,
      );
      expect(issued.number, 'F-2026-0001');
      await s.service.send(agencyOrgId, invoiceId, idempotencyKey: _key);
      expect(s.api.calls.map((c) => c.path), [
        '$base/invoices/$invoiceId/discard',
        '$base/invoices/$invoiceId/issue',
        '$base/invoices/$invoiceId/send',
      ]);
      for (final call in s.api.calls) {
        expect(call.body, isNull);
        expect(call.headers, {'Idempotency-Key': _key});
      }
    });

    test('règlement : montant entier, date ISO, clé dans le corps', () async {
      final s = _server(InvoicingApi(onWrite: (call) => <String, Object?>{}));
      await s.service.recordPayment(
        agencyOrgId,
        invoiceId,
        PaymentInput(
          amount: 14000,
          method: PaymentMethod.transfer,
          paidOn: DateTime(2026, 12, 20),
          reference: 'VIR-1',
        ),
        idempotencyKey: _key,
      );
      final call = s.api.calls.single;
      expect(call.path, '$base/invoices/$invoiceId/payments');
      expect(call.body, {
        'amount': 14000,
        'method': 'transfer',
        'paid_on': '2026-12-20',
        'reference': 'VIR-1',
        'idempotency_key': _key,
      });
    });

    test('annulation de règlement', () async {
      final s = _server(InvoicingApi(onWrite: (call) => <String, Object?>{}));
      await s.service.cancelPayment(
        agencyOrgId,
        paymentId,
        idempotencyKey: _key,
      );
      expect(
        s.api.calls.single.path,
        '$base/invoice-payments/$paymentId/cancel',
      );
      expect(s.api.calls.single.headers, {'Idempotency-Key': _key});
    });

    test('avoir : lignes et quantités, jamais de montant', () async {
      final s = _server(
        InvoicingApi(
          onWrite: (call) => {
            'data': invoiceJson(id: creditNoteId, kind: 'credit_note'),
          },
        ),
      );
      final note = await s.service.issueCreditNote(
        agencyOrgId,
        invoiceId,
        const CreditNoteInput(
          reason: 'Erreur de prix',
          lines: [CreditLineInput(lineId, 500)],
        ),
        idempotencyKey: _key,
      );
      expect(note.id, creditNoteId);
      final call = s.api.calls.single;
      expect(call.path, '$base/invoices/$invoiceId/credit-notes');
      expect(call.body, {
        'reason': 'Erreur de prix',
        'full': false,
        'lines': [
          {'line_id': lineId, 'quantity_milli': 500},
        ],
        'idempotency_key': _key,
      });
    });

    test('identifiant invalide : refusé avant tout appel', () async {
      final s = _server(InvoicingApi());
      expect(
        () => s.service.invoice(agencyOrgId, '../etc/passwd'),
        throwsA(anything),
      );
      expect(s.api.calls, isEmpty);
    });
  });
}
