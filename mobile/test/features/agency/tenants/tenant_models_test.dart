import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_form_rules.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_form_values.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_party.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_receipts.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_rent.dart';
import 'package:eguardimmo/features/agency/tenants/models/tenant_text_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/api_fixtures.dart';

final _today = DateTime(2026, 11, 22);

TenantInstallment _installment({
  required String status,
  required int total,
  int? outstanding,
  String start = '2026-11-01',
  String end = '2026-11-30',
  String? receipt,
}) => TenantInstallment.fromJson({
  'id': 'i-$status-$total',
  'lease': {'id': 'l1', 'reference': 'BL-1'},
  'period': {'start': start, 'end': end},
  'due_date': start,
  'status': status,
  'is_overdue': false,
  'amounts': {
    'total': {'amount': total, 'currency': 'EUR'},
  },
  'outstanding': outstanding == null
      ? null
      : {'amount': outstanding, 'currency': 'EUR'},
  'notice': {'id': 'n', 'number': 'AV-1', 'issued_on': start},
  'receipt': receipt == null
      ? null
      : {'id': 'r', 'number': receipt, 'issued_on': start},
});

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('quittances et finances', () {
    final installments = [
      _installment(status: 'issued', total: 97000, outstanding: 97000),
      _installment(
        status: 'partially_paid',
        total: 26237,
        outstanding: 10000,
        start: '2026-10-01',
        end: '2026-10-31',
      ),
      _installment(status: 'paid', total: 97000, receipt: 'AL-2'),
      _installment(status: 'cancelled', total: 97000),
      _installment(status: 'upcoming', total: 97000),
    ];

    test('les échéances à venir ne sont pas des quittances', () {
      expect(TenantReceipts.of(installments), hasLength(4));
    });

    test('états : impayée, payée, annulée', () {
      final states = [
        for (final receipt in TenantReceipts.of(installments)) receipt.state,
      ];
      expect(states, [
        ReceiptState.unpaid,
        ReceiptState.unpaid,
        ReceiptState.paid,
        ReceiptState.cancelled,
      ]);
    });

    test('total = soldé + impayé, annulées exclues', () {
      final finances = TenantReceipts.finances(
        TenantReceipts.of(installments),
        'EUR',
      );
      expect(finances.total, const Money(97000 + 26237 + 97000, 'EUR'));
      expect(finances.unpaid, const Money(107000, 'EUR'));
      expect(finances.paid.minor + finances.unpaid.minor, finances.total.minor);
    });

    test('numéro : quittance puis avis d’échéance', () {
      final receipts = TenantReceipts.of(installments);
      expect(receipts[0].number, 'AV-1');
      expect(receipts[2].number, 'AL-2');
    });

    test('libellé : loyer du mois ou régularisation de période', () {
      final loyer = TenantReceipt(_installment(status: 'issued', total: 1));
      expect(loyer.label, 'Loyer nov. 2026');
      final regularisation = TenantReceipt(
        _installment(
          status: 'issued',
          total: 1,
          start: '2026-01-01',
          end: '2026-12-31',
        ),
      );
      expect(regularisation.label, 'Régularisation 01/2026–12/2026');
    });

    test('filtres', () {
      final receipts = TenantReceipts.of(installments);
      List<ReceiptState> of(ReceiptFilter filter) => [
        for (final receipt in TenantReceipts.filtered(receipts, filter))
          receipt.state,
      ];
      expect(of(ReceiptFilter.all), hasLength(4));
      expect(of(ReceiptFilter.unpaid), hasLength(2));
      expect(of(ReceiptFilter.paid), [ReceiptState.paid]);
      expect(of(ReceiptFilter.cancelled), [ReceiptState.cancelled]);
    });

    test(
      'la fixture capturée donne une quittance impayée de 350 € restants',
      () {
        final data =
            (apiFixture('agency/people/installments')!
                    as Map<String, Object?>)['data']!
                as List<Object?>;
        final receipts = TenantReceipts.of([
          for (final entry in data)
            TenantInstallment.fromJson(entry! as Map<String, Object?>),
        ]);
        expect(receipts.single.state, ReceiptState.unpaid);
        expect(receipts.single.outstanding.minor, 35000);
        expect(receipts.single.number, 'AV-2026-0001');
      },
    );
  });

  group('règles du formulaire', () {
    Map<TenantField, String> check(
      TenantFormValues values, {
      bool invite = false,
      bool duplicateShown = false,
      bool duplicateAccepted = false,
    }) => TenantFormRules.validate(
      values,
      today: _today,
      invite: invite,
      duplicateShown: duplicateShown,
      duplicateAccepted: duplicateAccepted,
    );

    test('fiche vide : nom et contact requis', () {
      final errors = check(const TenantFormValues());
      expect(errors[TenantField.name], TenantFormRules.nameRequired);
      expect(errors[TenantField.contact], TenantFormRules.contactRequired);
    });

    test('fiche valide : aucune erreur', () {
      expect(
        check(
          const TenantFormValues(lastName: 'Dupont', email: 'a@exemple.fr'),
        ),
        isEmpty,
      );
    });

    test('e-mail, téléphone, naissance et adresse invalides', () {
      final errors = check(
        const TenantFormValues(
          lastName: 'Dupont',
          email: 'pas-un-email',
          phone: 'abc',
          birth: '31/02/2000',
          line1: '12 rue Zola',
        ),
      );
      expect(errors[TenantField.email], TenantFormRules.emailInvalid);
      expect(errors[TenantField.phone], TenantFormRules.phoneInvalid);
      expect(errors[TenantField.birth], TenantFormRules.birthInvalid);
      expect(errors[TenantField.address], TenantFormRules.addressIncomplete);
    });

    test('naissance dans le futur refusée', () {
      final errors = check(
        const TenantFormValues(
          lastName: 'Dupont',
          email: 'a@exemple.fr',
          birth: '01/01/2030',
        ),
      );
      expect(errors[TenantField.birth], TenantFormRules.birthInvalid);
    });

    test('société : raison sociale et SIREN à 9 chiffres', () {
      final errors = check(
        const TenantFormValues(
          kind: PartyKind.company,
          siren: '12345',
          email: 'a@exemple.fr',
        ),
      );
      expect(errors[TenantField.name], TenantFormRules.companyRequired);
      expect(errors[TenantField.siren], TenantFormRules.sirenInvalid);
    });

    test('invitation sans e-mail et doublon non confirmé', () {
      final errors = check(
        const TenantFormValues(lastName: 'Dupont', phone: '0612345678'),
        invite: true,
        duplicateShown: true,
      );
      expect(errors[TenantField.invite], TenantFormRules.inviteNeedsEmail);
      expect(errors[TenantField.duplicate], TenantFormRules.duplicateUnchecked);
      expect(
        check(
          const TenantFormValues(lastName: 'Dupont', phone: '0612345678'),
          duplicateShown: true,
          duplicateAccepted: true,
        ),
        isEmpty,
      );
    });

    test('champs requis restants : nom et e-mail', () {
      expect(TenantFormRules.requiredRemaining(const TenantFormValues()), 2);
      expect(
        TenantFormRules.requiredRemaining(
          const TenantFormValues(lastName: 'Dupont', email: 'a@exemple.fr'),
        ),
        0,
      );
    });

    test('date de naissance : jj/mm/aaaa aller-retour', () {
      final date = TenantFormValues.parseBirth('05/03/1990');
      expect(date, DateTime(1990, 3, 5));
      expect(TenantFormValues.formatBirth(date!), '05/03/1990');
      expect(TenantFormValues.parseBirth('31/02/1990'), isNull);
    });
  });

  group('texte collé', () {
    test('signature complète : nom, e-mail, téléphone, adresse', () {
      final result = TenantTextParser.parse(
        'Samson Kadja\n12 rue Émile Zola\n94450 Limeil-Brévannes\n'
        'skadja@exemple.fr\n06 12 34 56 78',
        const TenantFormValues(),
      );
      expect(result.values.firstName, 'Samson');
      expect(result.values.lastName, 'Kadja');
      expect(result.values.email, 'skadja@exemple.fr');
      expect(result.values.phone, '06 12 34 56 78');
      expect(result.values.line1, '12 rue Émile Zola');
      expect(result.values.postalCode, '94450');
      expect(result.values.city, 'Limeil-Brévannes');
      expect(result.found, 7);
    });

    test('texte sans information reconnue', () {
      final result = TenantTextParser.parse(
        'bonjour, merci de votre retour',
        const TenantFormValues(),
      );
      expect(result.found, 0);
    });

    test('les saisies existantes sont conservées', () {
      final result = TenantTextParser.parse(
        'skadja@exemple.fr',
        const TenantFormValues(lastName: 'Kadja'),
      );
      expect(result.values.lastName, 'Kadja');
      expect(result.values.email, 'skadja@exemple.fr');
    });
  });
}
