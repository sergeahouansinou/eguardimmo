import 'package:eguardimmo/features/agency/maintenance/detail/models/detail_commands.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/models/intervention_changes.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/models/quantity.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/models/quote_comparison.dart';
import 'package:eguardimmo/features/agency/maintenance/detail/models/tax_rate.dart';
import 'package:eguardimmo/features/agency/models/agency_intervention.dart';
import 'package:eguardimmo/features/agency/models/intervention_detail.dart';
import 'package:eguardimmo/features/agency/models/intervention_parts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/api_fixtures.dart';

InterventionDetail _detail() => InterventionDetail.fromJson(
  (apiObject('agency/intervention_invoiced')['data']! as Map).cast(),
);

Map<String, Object?> _data() =>
    apiObject('agency/intervention_invoiced')['data']! as Map<String, Object?>;

void main() {
  group('fiche facturée (réponse réelle du staging)', () {
    test('en-tête, adresse, locataires et contact prestataire', () {
      final detail = _detail();
      expect(detail.status, InterventionStatus.invoiced);
      expect(detail.lockVersion, 8);
      expect(detail.currency, 'EUR');
      expect(detail.place!.country, 'FR');
      expect(detail.tenants.single.name, 'Camille Hernandez');
      expect(detail.supplierContact!.name, '[TEST] Plomberie D');
      expect(detail.supplierContact!.phone, isNull);
      expect(detail.hasLiveInvoice, isTrue);
    });

    test('visite : créneau, présence, contact et statut', () {
      final visit = _detail().visits.single;
      expect(visit.status, VisitStatus.done);
      expect(visit.slot, VisitSlot.morning);
      expect(visit.presenceRequired, isTrue);
      expect(visit.contactName, 'Jean');
      expect(visit.status.isOpen, isFalse);
      expect(visit.requestedWhen, isNull);
    });

    test('devis : lignes, quantité en millièmes et totaux', () {
      final quote = _detail().quotes.single;
      expect(quote.kind, QuoteKind.supplement);
      expect(quote.status, QuoteStatus.received);
      expect(quote.totalGross.minor, 3000);
      expect(quote.totalNet!.minor, 2500);
      final line = quote.lines.single;
      expect(line.quantityMilli, 2500);
      expect(line.unitPrice, 1000);
      expect(line.taxRatePcm, 20000);
      expect(Quantity.format(line.quantityMilli), '2,5');
    });

    test('facture : ventilation, imputation active et reste à imputer', () {
      final invoice = _detail().invoices.single;
      expect(invoice.number, 'F-T1');
      expect(invoice.status, InvoiceStatus.recorded);
      expect(invoice.taxes.single.ratePcm, 20000);
      expect(invoice.taxes.single.base.minor, 2500);
      expect(invoice.activeAllocations.single.target, AllocationTarget.owner);
      expect(invoice.allocated.minor, 1000);
      expect(invoice.toAllocate.minor, 2000);
      expect(invoice.paid.minor, 0);
      expect(invoice.outstanding.minor, 3000);
    });

    test('pièces et évènements reconnus', () {
      final detail = _detail();
      expect(detail.files.first.fileKind, FileKind.quote);
      expect(detail.files.first.isPdf, isTrue);
      expect(detail.files.first.visibleToOwner, isFalse);
      expect(detail.events, hasLength(14));
      expect(detail.events.first.kind.label, isNotEmpty);
    });

    test('évènement inconnu : FormatException, pas de repli silencieux', () {
      final data = _data();
      ((data['events']! as List).first as Map<String, Object?>)['kind'] =
          'inconnu';
      expect(() => InterventionDetail.fromJson(data), throwsFormatException);
    });

    test('statut de visite inconnu : FormatException', () {
      final data = _data();
      ((data['visits']! as List).first as Map<String, Object?>)['status'] =
          'inconnu';
      expect(() => InterventionDetail.fromJson(data), throwsFormatException);
    });

    test('montant engagé null : zéro dans la devise', () {
      final data = _data();
      (data['committed_amount']! as Map<String, Object?>)['amount'] = null;
      final detail = InterventionDetail.fromJson(data);
      expect(detail.committed.minor, 0);
      expect(detail.committed.currency, 'EUR');
    });
  });

  group('taux de TVA', () {
    final terms = (apiObject('agency/tax_rate_terms')['data']! as List<Object?>)
        .map((e) => TaxRateOption.fromJson((e! as Map).cast()))
        .toList();

    test('clé, libellé français et taux en pour cent mille', () {
      expect(terms.first.key, 'fr_vat_normal');
      expect(terms.first.label, 'TVA 20 %');
      expect(terms.first.ratePcm, 20000);
    });

    test('filtre par pays et par date de validité', () {
      final day = DateTime(2026, 12, 21);
      expect(terms.first.availableFor('FR', day), isTrue);
      expect(terms.first.availableFor('BE', day), isFalse);
      expect(terms.first.availableFor('FR', DateTime(2010, 1, 1)), isFalse);
      expect(terms.first.availableFor(null, day), isTrue);
    });
  });

  group('quantité', () {
    test('saisie décimale convertie sans flottant', () {
      expect(Quantity.parseMilli('2,5'), 2500);
      expect(Quantity.parseMilli('2.125'), 2125);
      expect(Quantity.parseMilli('3'), 3000);
      expect(Quantity.parseMilli('0,001'), 1);
    });

    test('refus : vide, zéro, 4 décimales, texte, négatif', () {
      for (final text in ['', '0', '0,0', '1,2345', 'abc', '-1']) {
        expect(Quantity.parseMilli(text), isNull, reason: text);
      }
    });
  });

  group('devis saisi', () {
    const rate20 = 20000;

    test('totaux regroupés par taux, arrondi au plus proche', () {
      final lines = [
        const QuoteLineDraft(
          label: 'Joint',
          quantityMilli: 2500,
          unitPrice: 1000,
          taxRateKey: 'fr_vat_normal',
          taxRatePcm: rate20,
        ),
        const QuoteLineDraft(
          label: 'Main d’œuvre',
          quantityMilli: 1000,
          unitPrice: 5001,
          taxRateKey: 'fr_vat_intermediate',
          taxRatePcm: 10000,
        ),
      ];
      final totals = QuoteTotals.of(lines);
      expect(totals.net, 2500 + 5001);
      expect(totals.tax, 500 + 500);
      expect(totals.gross, 2500 + 5001 + 1000);
    });

    test('corps envoyé : quantité en millièmes, prix en unités mineures', () {
      final draft = QuoteDraft(
        reference: 'DEV-1',
        kind: QuoteKind.supplement,
        issuedOn: DateTime(2026, 12, 21),
        fileId: 'f1',
        message: 'Sous 8 jours',
        lines: const [
          QuoteLineDraft(
            label: 'Joint',
            quantityMilli: 2500,
            unitPrice: 1000,
            taxRateKey: 'fr_vat_normal',
            taxRatePcm: rate20,
            unit: 'u',
          ),
        ],
      );
      expect(draft.toJson(), {
        'reference': 'DEV-1',
        'kind': 'supplement',
        'issued_on': '2026-12-21',
        'valid_until': null,
        'proposed_on': null,
        'message': 'Sous 8 jours',
        'file_id': 'f1',
        'lines': [
          {
            'label': 'Joint',
            'quantity_milli': 2500,
            'unit': 'u',
            'unit_price': 1000,
            'tax_rate_key': 'fr_vat_normal',
          },
        ],
      });
    });

    test('facture : la clé d’idempotence part dans le corps', () {
      final draft = InvoiceDraft(
        number: 'F-1',
        invoiceOn: DateTime(2026, 12, 21),
        fileId: 'f2',
        taxes: const [
          InvoiceTaxDraft(taxRateKey: 'fr_vat_normal', base: 2500, tax: 500),
        ],
      );
      final body = draft.toJson('cle-1');
      expect(body['idempotency_key'], 'cle-1');
      expect(body['due_on'], isNull);
      expect(body['taxes'], [
        {'tax_rate_key': 'fr_vat_normal', 'base': 2500, 'tax': 500},
      ]);
    });
  });

  group('visites en conflit', () {
    test('même prestataire, même jour, même créneau', () {
      final visit = _detail().visits.single;
      expect(visit.conflictsWith(visit), isFalse);
    });
  });

  group('comparaison des devis', () {
    test('écarts avec le moins cher et avec le plafond', () {
      final data = _data();
      data['ceiling_amount'] = {'amount': 2800, 'currency': 'EUR'};
      final quotes = data['quotes']! as List<Object?>;
      final other =
          Map<String, Object?>.from(
              (quotes.first! as Map).cast<String, Object?>(),
            )
            ..['id'] = '01a29877-64d1-739f-8887-ad51450e1d29'
            ..['total_gross'] = {'amount': 4000, 'currency': 'EUR'};
      quotes.add(other);
      final rows = QuoteComparison.of(InterventionDetail.fromJson(data));
      expect(rows.map((r) => r.quote.totalGross.minor), [3000, 4000]);
      expect(rows.first.isCheapest, isTrue);
      expect(rows.last.gapToCheapest, 1000);
      expect(rows.first.gapToCeiling, 200);
      expect(rows.last.gapToCeiling, 1200);
    });

    test('sans plafond : pas d’écart calculé', () {
      final rows = QuoteComparison.of(_detail());
      expect(rows.single.gapToCeiling, isNull);
    });
  });

  group('modification de la fiche', () {
    test('seuls les champs changés partent', () {
      final detail = _detail();
      final changes = InterventionChanges.between(
        detail,
        title: detail.summary.title,
        description: detail.description,
        room: 'Cuisine',
        availability: detail.availability ?? '',
        priority: detail.priority,
        responsibility: detail.responsibility,
        dueOn: detail.dueOn,
        estimatedAmount: null,
      );
      expect(changes.fields, {'room': 'Cuisine'});
      expect(changes.invalid, isNull);
    });

    test('rien de changé : vide ; titre trop court : invalide', () {
      final detail = _detail();
      InterventionChanges build(String title) => InterventionChanges.between(
        detail,
        title: title,
        description: detail.description,
        room: detail.room ?? '',
        availability: detail.availability ?? '',
        priority: detail.priority,
        responsibility: detail.responsibility,
        dueOn: detail.dueOn,
        estimatedAmount: null,
      );
      expect(build(detail.summary.title).isEmpty, isTrue);
      expect(build('ab').invalid, isNotNull);
    });
  });
}
