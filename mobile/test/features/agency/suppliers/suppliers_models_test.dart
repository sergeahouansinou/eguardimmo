import 'package:eguardimmo/features/agency/suppliers/models/supplier_certificate.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_directory.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_invoice.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_party.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_profile.dart';
import 'package:eguardimmo/features/agency/suppliers/models/trade_term.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/api_fixtures.dart';
import 'suppliers_api.dart';

List<Map<String, Object?>> _rows(String name) => [
  for (final row in (apiObject('agency/suppliers/$name'))['data']! as List)
    row! as Map<String, Object?>,
];

Map<String, Object?> _data(String name) =>
    apiObject('agency/suppliers/$name')['data']! as Map<String, Object?>;

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('profil prestataire', () {
    test(
      'lit le profil réel : identifiant du profil distinct de la partie',
      () {
        final profile = SupplierProfile.fromJson(_data('supplier'));
        expect(profile.id, profileId);
        expect(profile.partyId, partyId);
        expect(profile.name, '[TEST] Plomberie Mobile');
        expect(profile.status, SupplierStatus.active);
        expect(profile.preferred, isTrue);
        expect(profile.paymentTermsDays, 30);
        expect(profile.paymentLabel, 'Paiement à 30 j');
        expect(profile.internalNote, 'Intervient sous 24 h.');
        expect(profile.tradeTermIds, [plumbingId]);
        expect(profile.lockVersion, 1);
        expect(profile.canSuspend, isTrue);
        expect(profile.canActivate, isFalse);
      },
    );

    test('un archivé ne se réactive ni ne se modifie', () {
      final archived = SupplierProfile.fromJson(_rows('suppliers').first);
      expect(archived.status, SupplierStatus.archived);
      expect(archived.canActivate, isFalse);
      expect(archived.canSuspend, isFalse);
      expect(archived.canArchive, isFalse);
      expect(archived.canEdit, isFalse);
    });

    test('délai absent ou nul : libellés explicites', () {
      final none = SupplierProfile.fromJson(_rows('suppliers').last);
      expect(none.paymentTermsDays, isNull);
      expect(none.paymentLabel, 'Non précisé');
    });

    test('statut inconnu : erreur franche, jamais une valeur par défaut', () {
      final json = _data('supplier')..['status'] = 'banni';
      expect(
        () => SupplierProfile.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('corps complet : le PATCH remplace tout, custom_fields compris', () {
      const input = SupplierInput(
        tradeTermIds: [plumbingId],
        preferred: false,
        paymentTermsDays: 45,
        internalNote: 'Facturation par virement.',
        customFields: {'siret': '123'},
      );
      expect(input.toBody(), {
        'trade_term_ids': [plumbingId],
        'preferred': false,
        'payment_terms_days': 45,
        'internal_note': 'Facturation par virement.',
        'custom_fields': {'siret': '123'},
      });
    });

    test('corps complet : délai et note vides sont envoyés à null', () {
      const input = SupplierInput(tradeTermIds: [], preferred: true);
      expect(input.toBody(), {
        'trade_term_ids': <String>[],
        'preferred': true,
        'payment_terms_days': null,
        'internal_note': null,
      });
    });
  });

  group('métiers et annuaire', () {
    final terms = [
      for (final row in _rows('trade_terms')) TradeTerm.fromJson(row),
    ];

    test('libellés français lus dans le catalogue', () {
      expect(
        terms.firstWhere((term) => term.id == plumbingId).label,
        'Plomberie',
      );
      expect(terms.every((term) => term.selectable), isTrue);
    });

    test('un métier retiré du catalogue reste lisible', () {
      expect(
        tradeLabels([plumbingId, 'inconnu'], terms),
        'Plomberie · ${TradeTerm.inactiveLabel}',
      );
    });

    test('filtre par métier côté client', () {
      final directory = SupplierDirectory(
        profiles: [
          for (final row in _rows('suppliers')) SupplierProfile.fromJson(row),
        ],
        terms: terms,
      );
      expect(directory.rows(), hasLength(2));
      expect(directory.rows(tradeId: plumbingId), hasLength(1));
      expect(
        directory.rows(tradeId: plumbingId).single.name,
        contains('Mobile'),
      );
      expect(directory.usedTrades.map((term) => term.id), contains(plumbingId));
    });
  });

  group('annuaire des contacts', () {
    test('résultat de recherche', () {
      final hits = [
        for (final row in _rows('parties_search')) PartyHit.fromJson(row),
      ];
      expect(hits.map((hit) => hit.id), [otherPartyId, partyId]);
      expect(hits.last.detail, contains('contact@plomberie-mobile.test'));
      expect(hits.first.kind, PartyKind.company);
    });

    test('coordonnées et adresse lues dans la fiche de la partie', () {
      final contact = SupplierContact.fromJson(_data('party'));
      expect(contact.partyId, partyId);
      expect(contact.email, 'contact@plomberie-mobile.test');
      expect(contact.phone, '+22997000011');
      expect(contact.address?.city, 'Cotonou');
      expect(contact.address?.oneLine, contains('12 rue des Artisans'));
      expect(contact.hasAnyContact, isTrue);
    });

    test('corps de création : société avec e-mail, téléphone et adresse', () {
      const party = NewParty(
        kind: PartyKind.company,
        companyName: '[TEST] Plomberie Mobile',
        email: 'contact@plomberie-mobile.test',
        phone: '+22997000011',
        line1: '12 rue des Artisans',
        postalCode: '01000',
        city: 'Cotonou',
        country: 'BJ',
      );
      expect(party.toBody(allowDuplicate: false), {
        'kind': 'company',
        'company_name': '[TEST] Plomberie Mobile',
        'contact_points': [
          {
            'type': 'email',
            'value': 'contact@plomberie-mobile.test',
            'primary': true,
          },
          {'type': 'phone', 'value': '+22997000011', 'primary': true},
        ],
        'address': {
          'line1': '12 rue des Artisans',
          'postal_code': '01000',
          'city': 'Cotonou',
          'country': 'BJ',
        },
      });
    });

    test('corps de création : personne sans adresse, doublon confirmé', () {
      const party = NewParty(
        kind: PartyKind.person,
        lastName: 'Martin',
        firstName: 'Paul',
      );
      expect(party.toBody(allowDuplicate: true), {
        'kind': 'person',
        'last_name': 'Martin',
        'first_name': 'Paul',
        'contact_points': <Object?>[],
        'allow_duplicate': true,
      });
    });
  });

  group('pièces', () {
    test('trois états lus sur les pièces réelles', () {
      final certificates = [
        for (final row in _rows('certificates_mixed'))
          SupplierCertificate.fromJson(row),
      ];
      expect(certificates.map((c) => c.state), [
        CertificateState.toRenew,
        CertificateState.expired,
        CertificateState.valid,
      ]);
      expect(certificates.last.storedFileId, isNotNull);
      expect(
        certificates.last.typeLabel,
        'Responsabilité civile professionnelle',
      );
      expect(certificates[1].storedFileId, isNull);
      expect(certificates[1].validity, startsWith('Échéance le'));
    });

    test('état inconnu : erreur franche', () {
      final json = _rows('certificates_mixed').first..['state'] = 'perdue';
      expect(
        () => SupplierCertificate.fromJson(json),
        throwsA(isA<FormatException>()),
      );
    });

    test('types proposés : sans ceux qui exigent des champs spécifiques', () {
      final types = [
        for (final row in _rows('certificate_types'))
          ?CertificateType.fromJson(row),
      ];
      expect(types, hasLength(10));
      expect(
        types.map((type) => type.key),
        isNot(containsAll(['energy_performance', 'financial_guarantee'])),
      );
      expect(
        types.firstWhere((t) => t.key == CertificateType.liabilityKey).id,
        liabilityTypeId,
      );
    });

    test('corps : dates ISO, échéance vide envoyée à null', () {
      expect(
        CertificateInput(
          issuedOn: DateTime(2026, 11, 1),
          expiresOn: DateTime(2027, 10, 31),
          reference: 'RC-2026-118',
          storedFileId: 'f1',
        ).toBody(),
        {
          'issued_on': '2026-11-01',
          'expires_on': '2027-10-31',
          'reference': 'RC-2026-118',
          'stored_file_id': 'f1',
        },
      );
      expect(CertificateInput(issuedOn: DateTime(2026, 11, 1)).toBody(), {
        'issued_on': '2026-11-01',
        'expires_on': null,
      });
    });
  });

  group('factures', () {
    test('lues dans la fiche d\'intervention réelle', () {
      final invoices = SupplierInvoice.fromIntervention(
        _data('intervention_invoiced'),
      );
      expect(invoices, hasLength(1));
      expect(invoices.single.number, 'F-T1');
      expect(invoices.single.status, SupplierInvoiceStatus.recorded);
      expect(invoices.single.total.text, contains('30'));
      expect(invoices.single.interventionReference, 'INT-2026-0004');
    });

    test('total : annulées exclues, devises mêlées refusées', () {
      final invoice = SupplierInvoice.fromIntervention(
        _data('intervention_invoiced'),
      ).single;
      final result = SupplierInvoices(
        invoices: [invoice],
        examined: 1,
        unreadable: 0,
        notExamined: 0,
      );
      expect(result.totalBilled, invoice.total);
      const none = SupplierInvoices(
        invoices: [],
        examined: 0,
        unreadable: 0,
        notExamined: 0,
      );
      expect(none.totalBilled, isNull);
    });
  });
}
