import 'package:eguardimmo/features/agency/contracts/models/contract_formats.dart';
import 'package:eguardimmo/features/agency/contracts/models/contract_input.dart';
import 'package:eguardimmo/features/agency/contracts/models/supplier_contract.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_party.dart';
import 'package:eguardimmo/features/agency/suppliers/models/supplier_profile.dart';
import 'package:eguardimmo/features/agency/suppliers/models/suppliers_home.dart';
import 'package:eguardimmo/features/agency/suppliers/models/trade_term.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/api_fixtures.dart';

List<SupplierContract> _contracts() => [
  for (final row
      in apiObject('agency/contracts/contracts_list')['data']! as List<Object?>)
    SupplierContract.fromJson(row! as Map<String, Object?>),
];

List<SupplierProfile> _suppliers() => [
  for (final row
      in apiObject('agency/suppliers/suppliers')['data']! as List<Object?>)
    SupplierProfile.fromJson(row! as Map<String, Object?>),
];

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  test('contrat lu tel que le sert l’API', () {
    final draft = _contracts().last;
    expect(draft.status, ContractStatus.draft);
    expect(draft.frequency, ContractFrequency.annual);
    expect(draft.amount.minor, 64000);
    expect(draft.amount.currency, 'EUR');
    expect(draft.endsOn, isNull);
    expect(draft.autoRenew, isTrue);
    expect(draft.renewalNoticeDays, 30);
    expect(draft.property?.name, 'Résidence Voisin');
    expect(draft.document?.sizeBytes, 95);
    expect(draft.createdByName, 'Awa Diallo');
    expect(contractPeriod(draft), '01 janv. 2027 - Indéterminée');
    expect(draft.canEdit, isTrue);
    expect(draft.canRenew, isFalse);
  });

  test('contrat actif : l’alerte d’expiration vient du serveur', () {
    final active = _contracts()[1];
    expect(active.isActive, isTrue);
    expect(active.expiresSoon, isTrue);
    expect(active.canRenew, isTrue);
    expect(active.propertyLabel, 'Contrat général');
  });

  test('statut ou fréquence inconnus : lecture refusée, jamais devinée', () {
    final body =
        apiObject('agency/contracts/contract_detail_active')['data']!
            as Map<String, Object?>;
    expect(
      () => SupplierContract.fromJson({...body, 'status': 'suspended'}),
      throwsFormatException,
    );
    expect(
      () => SupplierContract.fromJson({...body, 'frequency': 'daily'}),
      throwsFormatException,
    );
  });

  test(
    'corps d’écriture : liste blanche, préavis seulement si reconduction',
    () {
      final input = ContractInput(
        title: '  Entretien  ',
        amountMinor: 12000,
        frequency: ContractFrequency.monthly,
        startsOn: DateTime(2027, 3, 5),
        renewalNoticeDays: 30,
        contactName: ' ',
      );
      expect(input.toBody(lockVersion: 4), {
        'title': 'Entretien',
        'description': null,
        'property_id': null,
        'amount_minor': 12000,
        'frequency': 'monthly',
        'starts_on': '2027-03-05',
        'ends_on': null,
        'auto_renew': false,
        'renewal_notice_days': null,
        'contact_name': null,
        'lock_version': 4,
      });
    },
  );

  test('fournisseur lu avec date de référencement, contrats et contact', () {
    final supplier = _suppliers().last;
    expect(supplier.contractsCount, 2);
    expect(supplier.createdAt.year, 2026);
    expect(supplier.contact?.kind, PartyKind.company);
    expect(supplier.contact?.headline, 'Société · Champs-sur-Marne');
    expect(supplier.contact?.phone, '01 45 94 12 30');
    expect(supplier.paymentLabel, 'Paiement à 30 j');
  });

  test('accueil : filtres, recherche et chiffres de l’onglet Stats', () {
    final home = SuppliersHome(
      suppliers: _suppliers(),
      contracts: _contracts(),
      terms: [
        for (final row
            in apiObject('agency/suppliers/trade_terms')['data']!
                as List<Object?>)
          TradeTerm.fromJson(row! as Map<String, Object?>),
      ],
    );
    expect(home.activeSuppliers, 3);
    expect(home.preferredSuppliers, 1);
    expect(home.activeContracts, hasLength(1));
    expect(home.expiringSoon, 1);
    expect(home.activeTotal?.minor, 22000);
    expect(home.visibleSuppliers(SupplierFilter.suspended, ''), isEmpty);
    expect(
      home.visibleSuppliers(SupplierFilter.all, 'électricité'),
      hasLength(1),
    );
    expect(
      home.visibleContracts(ContractFilter.draft, '').single.title,
      'Contrôle électrique des parties communes',
    );
    expect(home.visibleContracts(ContractFilter.all, 'CT-2026'), hasLength(2));
  });
}
