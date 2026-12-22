import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/credit_note_entry.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/credit_note_filters.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_lookup_service.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_service.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/credit_note_detail_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/credit_note_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/credit_notes_viewmodel.dart';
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

InvoicingApi _withCreditNote({int gross = 9000}) {
  final noteJson = invoiceJson(
    id: creditNoteId,
    kind: 'credit_note',
    number: 'AV-2026-0001',
    creditedInvoiceId: invoiceId,
    creditReason: 'Remise commerciale',
    lines: [lineJson(quantity: 400, net: 8000, credited: lineId)],
    payments: [],
    sentAt: '2026-12-03T08:00:00+00:00',
  );
  return InvoicingApi(onWrite: (call) => {'data': noteJson})
    ..creditRows = [
      rowJson(
        id: creditNoteId,
        kind: 'credit_note',
        number: 'AV-2026-0001',
        state: 'credit_note',
        gross: gross,
        outstanding: null,
        sentAt: '2026-12-03T08:00:00+00:00',
      ),
    ]
    ..creditNotes = [
      {
        ...rowJson(id: creditNoteId, kind: 'credit_note'),
        'credited_invoice_id': invoiceId,
        'credit_reason': 'Remise commerciale',
        'status': 'issued',
      },
    ]
    ..others = {creditNoteId: noteJson};
}

void main() {
  group('registre des avoirs', () {
    test('charge les avoirs avec motif, origine et total visible', () async {
      final s = _server(_withCreditNote());
      final model = CreditNotesViewModel(s.service, agencyOrgId);
      await model.load();
      expect(model.visible, hasLength(1));
      expect(model.visible.single.reason, 'Remise commerciale');
      expect(model.visible.single.typeLabel, 'Partiel');
      expect(model.visibleTotal.minor, 9000);
      expect(model.currency, 'EUR');
    });

    test('recherche et filtres appliqués sans appel serveur', () async {
      final s = _server(_withCreditNote());
      final model = CreditNotesViewModel(s.service, agencyOrgId);
      await model.load();
      final calls = s.api.calls.length;
      model.filter(model.filters.copyWith(query: 'introuvable'));
      expect(model.visible, isEmpty);
      expect(model.visibleTotal.minor, 0);
      model.filter(const CreditNoteFilters(type: CreditTypeFilter.full));
      expect(model.visible, isEmpty);
      model.filter(const CreditNoteFilters(sending: CreditSendFilter.sent));
      expect(model.visible, hasLength(1));
      expect(s.api.calls, hasLength(calls));
    });

    test('envoi : POST sans corps puis relecture', () async {
      final s = _server(_withCreditNote());
      final model = CreditNotesViewModel(s.service, agencyOrgId);
      await model.load();
      expect(await model.send(creditNoteId), isA<WriteDone>());
      final post = _posts(s.api).single;
      expect(post.path, '$base/invoices/$creditNoteId/send');
      expect(post.body, isNull);
      expect(
        s.api.calls.where((c) => c.path == '$base/invoices/overview'),
        hasLength(2),
      );
    });

    test('avoir absent de la liste des avoirs : échec visible', () async {
      final server = _withCreditNote()..creditNotes = [];
      final model = CreditNotesViewModel(_server(server).service, agencyOrgId);
      await model.load();
      expect(model.state, isA<Failed<List<CreditNoteEntry>>>());
    });
  });

  group('fiche d’un avoir', () {
    test(
      'avoir, facture d’origine, avoirs de la facture, destinataire',
      () async {
        final server = _withCreditNote()
          ..invoice = invoiceJson(payments: [paymentJson()]);
        final s = _server(server);
        final model = CreditNoteDetailViewModel(
          s.service,
          s.lookup,
          agencyOrgId,
          creditNoteId,
        );
        await model.load();
        final file = model.state.dataOrNull!;
        expect(file.note.creditReason, 'Remise commerciale');
        expect(file.origin.id, invoiceId);
        expect(file.siblings.map((n) => n.id), [creditNoteId]);
        expect(file.recipient?.name, 'Camille Hernandez');
        expect(file.credited.minor, 24000);
      },
    );

    test(
      'un identifiant de facture au lieu d’un avoir : échec visible',
      () async {
        final s = _server(InvoicingApi());
        final model = CreditNoteDetailViewModel(
          s.service,
          s.lookup,
          agencyOrgId,
          invoiceId,
        );
        await model.load();
        expect(model.state, isA<Failed<CreditNoteFile>>());
      },
    );

    test('envoi : écriture puis relecture', () async {
      final server = _withCreditNote();
      final s = _server(server);
      final model = CreditNoteDetailViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        creditNoteId,
      );
      server.invoice = invoiceJson(payments: []);
      await model.load();
      expect(await model.send(), isA<WriteDone>());
      expect(_posts(s.api).single.path, '$base/invoices/$creditNoteId/send');
    });
  });

  group('formulaire d’avoir', () {
    InvoicingApi unpaid() => InvoicingApi(
      onWrite: (call) => call.path.endsWith('/send')
          ? <String, Object?>{}
          : {
              'data': invoiceJson(
                id: creditNoteId,
                kind: 'credit_note',
                number: 'AV-2026-0001',
                creditedInvoiceId: invoiceId,
              ),
            },
    )..invoice = invoiceJson(payments: [], outstanding: 24000);

    test('factures créditables : seules les factures avec reste dû', () async {
      final server = InvoicingApi()
        ..rows = [
          rowJson(),
          rowJson(
            id: draftId,
            status: 'draft',
            state: 'draft',
            outstanding: null,
          ),
          rowJson(id: creditNoteId, kind: 'credit_note', state: 'credit_note'),
          rowJson(
            id: '01a24d30-0000-7000-8000-000000000004',
            status: 'paid',
            state: 'paid',
            outstanding: 0,
          ),
          rowJson(
            id: '01a24d30-0000-7000-8000-000000000005',
            status: 'cancelled',
            state: 'cancelled',
          ),
        ];
      final model = CreditNoteFormViewModel(
        _server(server).service,
        agencyOrgId,
      );
      await model.load();
      expect(model.state.dataOrNull?.map((r) => r.id), [invoiceId]);
    });

    test('choix d’une facture : lignes et avoirs déjà émis relus', () async {
      final s = _server(_withCreditNote()..invoice = invoiceJson(payments: []));
      final model = CreditNoteFormViewModel(s.service, agencyOrgId);
      await model.load();
      await model.selectInvoice(invoiceId);
      final context = model.context!;
      expect(context.remainingMilli(context.invoice.lines.single), 600);
      expect(model.selectedId, invoiceId);
      expect(model.loadingContext, isFalse);
    });

    test('facture illisible : message, pas de contexte', () async {
      final api = FakeApiClient((call) {
        if (call.path == '$base/invoices/$invoiceId') {
          return problem(404, 'not_found', 'Introuvable.');
        }
        return InvoicingApi().call(call);
      });
      final model = CreditNoteFormViewModel(InvoicingService(api), agencyOrgId);
      await model.load();
      await model.selectInvoice(invoiceId);
      expect(model.context, isNull);
      expect(model.contextError, isNotEmpty);
    });

    test(
      'total : TTC annoncé, plafond local si des règlements existent',
      () async {
        final paid = InvoicingApi()..invoice = invoiceJson();
        final model = CreditNoteFormViewModel(
          _server(paid).service,
          agencyOrgId,
        );
        await model.load();
        await model.selectInvoice(invoiceId);
        expect(model.preview?.gross.minor, 24000);
        expect(model.outstanding?.minor, 14000);
        expect(model.overOutstanding, isTrue);
        final clean = CreditNoteFormViewModel(
          _server(unpaid()).service,
          agencyOrgId,
        );
        await clean.load();
        await clean.selectInvoice(invoiceId);
        expect(clean.overOutstanding, isFalse);
      },
    );

    test('partiel : une unité par pas, plafonnée, aperçu en entiers', () async {
      final model = CreditNoteFormViewModel(
        _server(unpaid()).service,
        agencyOrgId,
      );
      await model.load();
      await model.selectInvoice(invoiceId);
      model.setFull(false);
      expect(model.preview?.gross.minor, 0);
      model.step(lineId, 1);
      model.step(lineId, 1);
      expect(model.quantities[lineId], 1000);
      expect(model.preview?.net.minor, 20000);
      expect(model.preview?.tax.minor, 4000);
      expect(model.preview?.gross.minor, 24000);
      model.step(lineId, -1);
      expect(model.quantities[lineId], 0);
    });

    test('émission totale : corps sans montant, puis envoi demandé', () async {
      final s = _server(unpaid());
      final model = CreditNoteFormViewModel(s.service, agencyOrgId);
      await model.load();
      await model.selectInvoice(invoiceId);
      final (result, outcome) = await model.issue('Erreur de prix');
      expect(result, isA<WriteDone>());
      expect(outcome?.note.number, 'AV-2026-0001');
      expect(outcome?.sent, isTrue);
      final posts = _posts(s.api);
      expect(posts.map((c) => c.path), [
        '$base/invoices/$invoiceId/credit-notes',
        '$base/invoices/$creditNoteId/send',
      ]);
      final body = posts.first.body! as Map<String, Object?>;
      expect(body['full'], isTrue);
      expect(body['reason'], 'Erreur de prix');
      expect(body.keys, isNot(contains('amount')));
      expect(body.keys, isNot(contains('lines')));
    });

    test('émission partielle sans envoi : lignes en millièmes', () async {
      final s = _server(unpaid());
      final model = CreditNoteFormViewModel(s.service, agencyOrgId);
      await model.load();
      await model.selectInvoice(invoiceId);
      model
        ..setFull(false)
        ..setSend(false)
        ..step(lineId, 1);
      final (result, outcome) = await model.issue('Remise');
      expect(result, isA<WriteDone>());
      expect(outcome?.sendRequested, isFalse);
      final post = _posts(s.api).single;
      final body = post.body! as Map<String, Object?>;
      expect(body['full'], isFalse);
      expect(body['lines'], [
        {'line_id': lineId, 'quantity_milli': 1000},
      ]);
    });

    test('envoi refusé : l’avoir reste émis, le refus est annoncé', () async {
      final server = InvoicingApi(
        onWrite: (call) => call.path.endsWith('/send')
            ? problem(422, 'invoice_party_no_email', 'Aucune adresse e-mail.')
            : {
                'data': invoiceJson(
                  id: creditNoteId,
                  kind: 'credit_note',
                  number: 'AV-2026-0001',
                ),
              },
      )..invoice = invoiceJson(payments: [], outstanding: 24000);
      final model = CreditNoteFormViewModel(
        _server(server).service,
        agencyOrgId,
      );
      await model.load();
      await model.selectInvoice(invoiceId);
      final (result, outcome) = await model.issue('Erreur');
      expect(result, isA<WriteDone>());
      expect(outcome?.sendError, contains('adresse'));
      expect(outcome?.sent, isFalse);
    });

    test('refus du serveur : aucun avoir mémorisé', () async {
      final server = InvoicingApi(
        onWrite: (call) => problem(
          422,
          'invoice_credit_exceeds_outstanding',
          'L’avoir dépasse le reste dû.',
        ),
      )..invoice = invoiceJson(payments: [], outstanding: 24000);
      final model = CreditNoteFormViewModel(
        _server(server).service,
        agencyOrgId,
      );
      await model.load();
      await model.selectInvoice(invoiceId);
      final (result, outcome) = await model.issue('Erreur');
      expect((result as WriteRefused).message, contains('reste dû'));
      expect(outcome, isNull);
    });
  });
}
