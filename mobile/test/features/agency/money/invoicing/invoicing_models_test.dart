import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/catalog_models.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/credit_note_context.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/credit_note_entry.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/credit_note_filters.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/draft_input.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_detail.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_enums.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_overview.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_query.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/invoice_row.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/payment_credit_input.dart';
import 'package:eguardimmo/features/agency/money/invoicing/models/quantity.dart';
import 'package:flutter_test/flutter_test.dart';

import 'invoicing_fixtures.dart';

void main() {
  group('quantités et taux', () {
    test('saisie décimale en millièmes, virgule ou point', () {
      expect(Milli.parseQuantity('1'), 1000);
      expect(Milli.parseQuantity('1,5'), 1500);
      expect(Milli.parseQuantity('0.125'), 125);
      expect(Milli.parseQuantity(' 2 '), 2000);
    });

    test('refuse vide, zéro, quatre décimales, négatif et texte', () {
      for (final text in ['', '0', '0,000', '1,2345', '-1', 'abc', '1,5,2']) {
        expect(Milli.parseQuantity(text), isNull, reason: text);
      }
    });

    test('formatage sans zéro inutile', () {
      expect(Milli.formatQuantity(1000), '1');
      expect(Milli.formatQuantity(1500), '1,5');
      expect(Milli.formatQuantity(125), '0,125');
      expect(Milli.formatRate(20000), '20');
      expect(Milli.formatRate(5500), '5,5');
    });

    test('net de ligne arrondi au demi supérieur, en entiers', () {
      expect(Milli.lineNet(20000, 1000), 20000);
      expect(Milli.lineNet(333, 1500), 500);
      expect(Milli.lineNet(1, 500), 1);
      expect(Milli.lineNet(1, 499), 0);
      expect(Milli.lineNet(9000000000000, 1000000000), 9000000000000000000);
    });
  });

  group('aperçu des factures', () {
    test('ligne, indicateurs, onglets et totaux de la vraie réponse', () {
      final overview = InvoiceOverview.fromJson(
        overviewJson([
          rowJson(),
          rowJson(
            id: draftId,
            number: null,
            status: 'draft',
            state: 'draft',
            outstanding: null,
          ),
        ]),
      );
      expect(overview.rows, hasLength(2));
      expect(overview.rows.first.title, 'F-2026-0001');
      expect(overview.rows.first.recipientLabel, 'Camille Hernandez');
      expect(overview.rows.first.outstanding?.minor, 24000);
      expect(overview.rows.last.title, 'Brouillon');
      expect(overview.rows.last.outstanding, isNull);
      expect(overview.count('overdue'), 1);
      expect(overview.receivable.amount.minor, 48000);
      expect(overview.invoiced.count, 1);
      expect(overview.totalGross.minor, 24000);
      expect(overview.currency, 'EUR');
    });

    test('statut inconnu : erreur de format, pas de valeur par défaut', () {
      expect(
        () => InvoiceOverview.fromJson(
          overviewJson([rowJson(status: 'bizarre')]),
        ),
        throwsFormatException,
      );
    });

    test('un compteur d’onglet non entier est refusé', () {
      final body = overviewJson([]);
      final meta = body['meta']! as Map<String, Object?>;
      meta['tabs'] = <String, Object?>{'all': '3'};
      expect(() => InvoiceOverview.fromJson(body), throwsFormatException);
    });
  });

  group('fiche', () {
    test('lignes, TVA, règlements et reste dû du serveur', () {
      final invoice = InvoiceDetail.fromJson(invoiceJson());
      expect(invoice.lines.single.quantityMilli, 1000);
      expect(invoice.lines.single.netAmount, 20000);
      expect(invoice.taxes.single.taxAmount, 4000);
      expect(invoice.payments.single.amount.minor, 10000);
      expect(invoice.payments.single.method, PaymentMethod.transfer);
      expect(invoice.outstanding?.minor, 14000);
      expect(invoice.totalGross.minor, 24000);
      expect(invoice.canRecordPayment, isTrue);
      expect(invoice.canCredit, isTrue);
      expect(invoice.canEdit, isFalse);
    });

    test('brouillon : modifiable, ni règlement ni avoir', () {
      final draft = InvoiceDetail.fromJson(
        invoiceJson(
          id: draftId,
          status: 'draft',
          number: null,
          outstanding: null,
          payments: [],
        ),
      );
      expect(draft.canEdit, isTrue);
      expect(draft.canRecordPayment, isFalse);
      expect(draft.canCredit, isFalse);
      expect(draft.canSend, isFalse);
      expect(draft.title, 'Brouillon');
    });

    test('avoir : lien vers la facture d’origine, jamais règlement', () {
      final note = InvoiceDetail.fromJson(
        invoiceJson(
          id: creditNoteId,
          kind: 'credit_note',
          number: 'AV-2026-0001',
          creditedInvoiceId: invoiceId,
          creditReason: 'Erreur de prix',
          lines: [lineJson(credited: lineId)],
          payments: [],
        ),
      );
      expect(note.isCreditNote, isTrue);
      expect(note.creditedInvoiceId, invoiceId);
      expect(note.lines.single.creditedLineId, lineId);
      expect(note.canRecordPayment, isFalse);
      expect(note.canCredit, isFalse);
    });

    test('destinataire : société ou particulier', () {
      expect(
        PartyContact.fromJson(
          partyShowJson(kind: 'company')['data']! as Map<String, Object?>,
        ).kindLabel,
        'société',
      );
      expect(
        PartyContact.fromJson(partyShowJson()['data']! as Map<String, Object?>)
            .kindLabel,
        'particulier',
      );
    });

    test('un règlement annulé n’est pas compté', () {
      final invoice = InvoiceDetail.fromJson(
        invoiceJson(
          payments: [paymentJson(cancelledAt: '2026-12-11T10:00:00+00:00')],
        ),
      );
      expect(invoice.payments.single.isCancelled, isTrue);
      expect(invoice.activePayments, isEmpty);
      expect(invoice.received().minor, 0);
    });
  });

  group('référentiels', () {
    test('taux de TVA en vigueur, depuis les valeurs du serveur', () {
      final terms = [
        for (final entry in taxRatesJson()['data']! as List<Object?>)
          CatalogTerm.fromJson(entry! as Map<String, Object?>),
      ];
      final rates = TaxRateOption.from(terms, DateTime(2026, 12, 21));
      expect(rates.map((r) => r.ratePcm), [20000, 5500]);
      expect(rates.first.category, TaxCategory.standard);
      expect(TaxRateOption.from(terms, DateTime(2010)), isEmpty);
    });

    test('destinataire : adresse principale seulement', () {
      final contact = PartyContact.fromJson(
        (partyShowJson()['data']! as Map<String, Object?>),
      );
      expect(contact.email, 'camille@example.test');
      final sans = PartyContact.fromJson(
        (partyShowJson(withEmail: false)['data']! as Map<String, Object?>),
      );
      expect(sans.email, isNull);
    });
  });

  group('corps des écritures', () {
    test('brouillon : entiers et dates ISO, aucun total ni numéro', () {
      final input = DraftInput(
        recipientPartyId: partyId,
        dueOn: DateTime(2026, 12, 31),
        lines: const [
          DraftLineInput(
            itemTermId: termId,
            description: 'Honoraires',
            quantityMilli: 1500,
            unitPrice: 20000,
            taxCategory: TaxCategory.standard,
            taxRateKey: 'fr_vat_normal',
          ),
        ],
      );
      final json = input.toJson();
      expect(json['due_on'], '2026-12-31');
      expect(json['service_from'], isNull);
      expect(json.keys, isNot(contains('total_gross')));
      expect(json.keys, isNot(contains('number')));
      final line = (json['lines']! as List<Object?>).single! as Map;
      expect(line['quantity_milli'], 1500);
      expect(line['unit_price'], 20000);
      expect(line['tax_category'], 'S');
      expect(line['tax_rate_key'], 'fr_vat_normal');
    });

    test('règlement et avoir', () {
      final payment = PaymentInput(
        amount: 14000,
        method: PaymentMethod.cheque,
        paidOn: DateTime(2026, 12, 20),
      ).toJson();
      expect(payment['paid_on'], '2026-12-20');
      expect(payment['method'], 'cheque');
      expect(payment.containsKey('reference'), isFalse);
      expect(const CreditNoteInput(reason: 'Erreur', full: true).toJson(), {
        'reason': 'Erreur',
        'full': true,
      });
      expect(
        const CreditNoteInput(
          reason: 'Erreur',
          lines: [CreditLineInput(lineId, 500)],
        ).toJson(),
        {
          'reason': 'Erreur',
          'full': false,
          'lines': [
            {'line_id': lineId, 'quantity_milli': 500},
          ],
        },
      );
    });

    test('sélection : paramètres envoyés au serveur', () {
      expect(
        const InvoiceQuery(
          scope: InvoiceScope.overdue,
          search: ' F-2026 ',
        ).toQuery(),
        {'tab': 'overdue', 'q': 'F-2026'},
      );
      expect(const InvoiceQuery(scope: InvoiceScope.creditNote).toQuery(), {
        'state': 'credit_note',
      });
      expect(const InvoiceQuery(scope: InvoiceScope.cancelled).toQuery(), {
        'state': 'cancelled',
      });
    });

    test('statuts proposés sur la liste des factures', () {
      expect(InvoiceScope.invoiceFilters.map((s) => s.label), [
        'Tous',
        'Brouillon',
        'Émise',
        'Partielle',
        'Payée',
        'En retard',
        'Annulée',
      ]);
    });
  });

  group('avoirs', () {
    CreditNoteEntry entry({
      required String id,
      required String number,
      required int gross,
      String recipient = 'Camille Hernandez',
      String issuedOn = '2026-12-01',
      String? sentAt,
      int originGross = 24000,
      String originNumber = 'F-2026-0001',
    }) => CreditNoteEntry(
      row: InvoiceRow.fromJson(
        rowJson(
          id: id,
          kind: 'credit_note',
          number: number,
          state: 'credit_note',
          gross: gross,
          outstanding: null,
          recipient: recipient,
          issuedOn: issuedOn,
          sentAt: sentAt,
        ),
      ),
      reason: 'Erreur',
      origin: CreditedInvoice(
        id: invoiceId,
        title: originNumber,
        totalGross: Money(originGross, 'EUR'),
      ),
    );

    test('total ou partiel : comparé au TTC de la facture d’origine', () {
      expect(entry(id: 'a', number: 'AV-1', gross: 24000).isFull, isTrue);
      expect(entry(id: 'a', number: 'AV-1', gross: 9000).typeLabel, 'Partiel');
    });

    test('recherche, filtres, tri et nombre de filtres actifs', () {
      final all = [
        entry(
          id: 'a',
          number: 'AV-1',
          gross: 24000,
          issuedOn: '2026-10-01',
          sentAt: '2026-10-02T08:00:00+00:00',
        ),
        entry(
          id: 'b',
          number: 'AV-2',
          gross: 9000,
          recipient: 'Hélène Marchand',
          issuedOn: '2026-11-01',
          originNumber: 'F-2026-0019',
        ),
      ];
      List<String> ids(CreditNoteFilters f) => [
        for (final e in f.apply(all)) e.row.id,
      ];
      expect(ids(const CreditNoteFilters()), ['b', 'a']);
      expect(ids(const CreditNoteFilters(newestFirst: false)), ['a', 'b']);
      expect(ids(const CreditNoteFilters(query: 'f-2026-0019')), ['b']);
      expect(ids(const CreditNoteFilters(query: 'hélène')), ['b']);
      expect(ids(const CreditNoteFilters(type: CreditTypeFilter.full)), ['a']);
      expect(ids(const CreditNoteFilters(sending: CreditSendFilter.unsent)), [
        'b',
      ]);
      expect(
        const CreditNoteFilters(
          type: CreditTypeFilter.partial,
          newestFirst: false,
        ).activeCount,
        2,
      );
      expect(const CreditNoteFilters(query: 'x').activeCount, 0);
    });
  });

  group('contexte d’un avoir', () {
    InvoiceDetail origin() => InvoiceDetail.fromJson(
      invoiceJson(
        lines: [
          lineJson(quantity: 2000, net: 40000),
          lineJson(id: lineTwoId, quantity: 1000, unitPrice: 10000, net: 10000),
        ],
        payments: [],
        outstanding: 60000,
      ),
    );

    test('restant par ligne après un avoir déjà émis', () {
      final note = InvoiceDetail.fromJson(
        invoiceJson(
          id: creditNoteId,
          kind: 'credit_note',
          creditedInvoiceId: invoiceId,
          lines: [lineJson(quantity: 1000, net: 20000, credited: lineId)],
          payments: [],
        ),
      );
      final context = CreditNoteContext.of(origin(), [note]);
      final first = context.invoice.lines.first;
      expect(context.remainingMilli(first), 1000);
      expect(context.creditedGross, 24000);
    });

    test('pas d’une unité, plafonné au restant', () {
      final context = CreditNoteContext.of(origin(), const []);
      final line = context.invoice.lines.first;
      expect(context.step(line, 0, 1), 1000);
      expect(context.step(line, 1000, 1), 2000);
      expect(context.step(line, 2000, 1), 2000);
      expect(context.step(line, 0, -1), 0);
    });

    test('aperçu partiel : net, TVA par taux au demi supérieur, TTC', () {
      final context = CreditNoteContext.of(origin(), const []);
      final ids = context.invoice.lines.map((l) => l.id).toList();
      final preview = context.partial({ids[0]: 1000, ids[1]: 1000});
      expect(preview.net.minor, 30000);
      expect(preview.tax.minor, 6000);
      expect(preview.gross.minor, 36000);
      expect(context.partial(const {}).gross.minor, 0);
    });

    test('avoir total : TTC de la facture moins les avoirs émis', () {
      final context = CreditNoteContext.of(origin(), const []);
      expect(context.fullGross.minor, 24000);
    });
  });
}
