import 'package:eguardimmo/core/state/idempotent_writes.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/draft_input.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_enums.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/payment_credit_input.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_lookup_service.dart';
import 'package:eguardimmo/features/agency/money/invoicing/services/invoicing_service.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/credit_note_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/invoice_form_viewmodel.dart';
import 'package:eguardimmo/features/agency/money/invoicing/viewmodels/lookup_viewmodels.dart';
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

const _input = DraftInput(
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
);

void main() {
  group('formulaire de brouillon', () {
    test('création : devise, natures utilisables et taux en vigueur', () async {
      final s = _server(InvoicingApi(onWrite: (c) => {'data': invoiceJson()}));
      final model = InvoiceFormViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        clock: () => DateTime(2026, 12, 21),
      );
      await model.load();
      final context = model.state.dataOrNull!;
      expect(context.currency, 'EUR');
      expect(context.itemTerms, hasLength(1));
      expect(context.taxRates.map((r) => r.key), [
        'fr_vat_normal',
        'fr_vat_reduced',
      ]);
      expect(context.draft, isNull);
      final result = await model.save(_input);
      expect(result, isA<WriteDone>());
      expect(model.saved?.id, invoiceId);
      expect(_posts(s.api).single.path, '$base/invoices');
    });

    test('modification : charge le brouillon puis PATCH', () async {
      final server = InvoicingApi(onWrite: (c) => {'data': invoiceJson()})
        ..invoice = invoiceJson(
          id: draftId,
          status: 'draft',
          number: null,
          outstanding: null,
          payments: [],
        );
      final s = _server(server);
      final model = InvoiceFormViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        draftId: draftId,
        clock: () => DateTime(2026, 12, 21),
      );
      await model.load();
      expect(model.state.dataOrNull?.draft?.id, draftId);
      expect(model.state.dataOrNull?.recipient?.name, 'Camille Hernandez');
      await model.save(_input);
      final call = s.api.calls.last;
      expect(call.method, 'PATCH');
      expect(call.path, '$base/invoices/$draftId');
    });

    test('une pièce déjà émise ne peut pas être modifiée', () async {
      final s = _server(InvoicingApi());
      final model = InvoiceFormViewModel(
        s.service,
        s.lookup,
        agencyOrgId,
        draftId: invoiceId,
      );
      await model.load();
      expect(model.state, isA<Failed<InvoiceFormContext>>());
    });

    test('refus 422 : erreurs par ligne conservées', () async {
      final api = FakeApiClient((call) {
        if (call.method == 'POST') {
          return problem(
            422,
            'invoice_tax_rate_not_allowed',
            'Taux non autorisé.',
            fieldErrors: {
              'lines.0.tax_rate_key': ['Taux non autorisé pour cette nature.'],
            },
          );
        }
        return InvoicingApi().call(call);
      });
      final model = InvoiceFormViewModel(
        InvoicingService(api),
        InvoicingLookupService(api),
        agencyOrgId,
      );
      await model.load();
      final result = await model.save(_input) as WriteRefused;
      expect(result.fieldErrors.keys, ['lines.0.tax_rate_key']);
      expect(model.saved, isNull);
    });
  });

  group('formulaire d’avoir', () {
    test('quantités déjà créditées par ligne d’origine', () async {
      final noteJson = invoiceJson(
        id: creditNoteId,
        kind: 'credit_note',
        creditedInvoiceId: invoiceId,
        lines: [lineJson(quantity: 400, credited: lineId)],
        payments: [],
      );
      final server = InvoicingApi()
        ..creditNotes = [
          {
            ...rowJson(id: creditNoteId, kind: 'credit_note'),
            'credited_invoice_id': invoiceId,
          },
        ];
      final api = FakeApiClient(
        (call) => call.path == '$base/invoices/$creditNoteId'
            ? {'data': noteJson}
            : server.call(call),
      );
      final model = CreditNoteFormViewModel(
        InvoicingService(api),
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      final context = model.state.dataOrNull!;
      expect(context.remaining(lineId, 1000), 600);
      expect(context.remaining(lineTwoId, 2000), 2000);
    });

    test('émission : corps sans montant, résultat relu du serveur', () async {
      final s = _server(
        InvoicingApi(
          onWrite: (call) => {
            'data': invoiceJson(id: creditNoteId, kind: 'credit_note'),
          },
        ),
      );
      final model = CreditNoteFormViewModel(s.service, agencyOrgId, invoiceId);
      await model.load();
      final result = await model.issue(
        const CreditNoteInput(reason: 'Erreur de prix', full: true),
      );
      expect(result, isA<WriteDone>());
      expect(model.issued?.id, creditNoteId);
      final body = _posts(s.api).single.body! as Map<String, Object?>;
      expect(body.keys, isNot(contains('amount')));
      expect(body['full'], isTrue);
    });

    test('plafond dépassé : refus affiché, aucun avoir mémorisé', () async {
      final api = FakeApiClient((call) {
        if (call.method == 'POST') {
          return problem(
            422,
            'invoice_credit_exceeds_outstanding',
            'L’avoir dépasse le reste dû.',
          );
        }
        return InvoicingApi().call(call);
      });
      final model = CreditNoteFormViewModel(
        InvoicingService(api),
        agencyOrgId,
        invoiceId,
      );
      await model.load();
      final result = await model.issue(
        const CreditNoteInput(reason: 'Erreur', full: true),
      ) as WriteRefused;
      expect(result.message, contains('reste dû'));
      expect(model.issued, isNull);
    });
  });

  group('recherches', () {
    test('destinataires : recherche serveur, même texte ignoré', () async {
      final s = _server(InvoicingApi());
      final model = PartySearchViewModel(s.lookup, agencyOrgId);
      await model.load();
      await model.search('Cam');
      await model.search('Cam');
      final queries = [for (final call in s.api.calls) call.query!];
      expect(queries, hasLength(2));
      expect(queries.last['q'], 'Cam');
      expect(model.state.dataOrNull, hasLength(1));
    });

    test(
      'factures créditables : exclut brouillons, avoirs et soldées',
      () async {
        final server = InvoicingApi()
          ..rows = [
            rowJson(),
            rowJson(
              id: draftId,
              status: 'draft',
              state: 'draft',
              outstanding: null,
            ),
            rowJson(
              id: creditNoteId,
              kind: 'credit_note',
              state: 'credit_note',
            ),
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
        final model = CreditableInvoicesViewModel(
          _server(server).service,
          agencyOrgId,
        );
        await model.load();
        expect(model.state.dataOrNull?.map((r) => r.id), [invoiceId]);
      },
    );
  });
}
