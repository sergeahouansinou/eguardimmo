import 'package:eguardimmo/features/agency/leases/models/lease_detail.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_draft.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_enums.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_follow_up.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_regime.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_summary.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';

Map<String, Object?> _data(String name) =>
    apiObject('agency/leases/$name')['data']! as Map<String, Object?>;

List<Map<String, Object?>> _rows(String name) => [
  for (final entry
      in apiObject('agency/leases/$name')['data']! as List<Object?>)
    entry! as Map<String, Object?>,
];

void main() {
  final today = DateTime(2026, 11, 15);

  group('résumé de bail', () {
    test('lit référence, phase, lot principal et locataires', () {
      final lease = LeaseSummary.fromJson(_rows('lease_page').first);
      expect(lease.reference, 'BAIL-2026-0001');
      expect(lease.status, LeaseStatus.signed);
      expect(lease.phase, LeasePhase.running);
      expect(lease.startsOn, DateTime(2026));
      expect(lease.endDate, DateTime(2028, 12, 31));
      expect(lease.mainUnit?.label, 'Résidence Les Tilleuls · A12');
      expect(lease.tenantNames, 'Awa Diallo, Koffi Mensah');
      expect(lease.lockVersion, 4);
      expect(lease.isArchived, isFalse);
    });

    test('le brouillon n’a pas de fin lue : end_date est incluse', () {
      final draft = LeaseSummary.fromJson(_rows('lease_page')[1]);
      expect(draft.phase, LeasePhase.draft);
      expect(draft.endDate, DateTime(2029, 11, 30));
    });

    test('l’échéance sous 90 jours ne vaut que pour un bail en cours', () {
      final soon = LeaseSummary.fromJson(_rows('lease_page').last);
      expect(soon.endDate, DateTime(2026, 12, 14));
      expect(soon.endsSoon(today), isTrue);
      final far = LeaseSummary.fromJson(_rows('lease_page').first);
      expect(far.endsSoon(today), isFalse);
      final upcoming = LeaseSummary.fromJson(_rows('lease_page')[2]);
      expect(upcoming.endsSoon(today), isFalse);
    });

    test('un statut inconnu est refusé, jamais deviné', () {
      final broken = {..._rows('lease_page').first, 'status': 'zombie'};
      expect(() => LeaseSummary.fromJson(broken), throwsFormatException);
    });
  });

  group('fiche de bail', () {
    final lease = Lease.fromJson(_data('lease_signed'));

    test('lit lots, parties, garant et composantes en vigueur', () {
      expect(lease.units.single.isMain, isTrue);
      expect(lease.parties, hasLength(3));
      final guarantor = lease.parties.last;
      expect(guarantor.role, PartyRole.guarantor);
      expect(guarantor.guaranteesPartyId, lease.parties.first.party.id);
      expect(guarantor.guarantee?.limit.minor, 500000);
      expect(guarantor.guarantee?.endsOn, DateTime(2028, 12, 31));
      expect(lease.rent?.minor, 85000);
      expect(lease.deposit?.component.isDeposit, isTrue);
      expect(lease.revisableTerms.map((t) => t.component.name), [
        'Loyer',
        'Charges',
      ]);
    });

    test('un bail signé en cours ouvre les opérations, pas la signature', () {
      expect(lease.canOperate, isTrue);
      expect(lease.canSign, isFalse);
      expect(lease.canEditAll, isFalse);
      expect(lease.canEditLight, isTrue);
      expect(lease.canDocuments, isTrue);
      expect(lease.canRenew, isTrue);
      expect(lease.canArchive, isFalse);
      expect(lease.signedFileId, isNotNull);
    });

    test('un brouillon se signe, s’annule et se modifie en entier', () {
      final draft = Lease.fromJson(_data('lease_draft'));
      expect(draft.canSign, isTrue);
      expect(draft.canCancel, isTrue);
      expect(draft.canEditAll, isTrue);
      expect(draft.canOperate, isFalse);
      expect(draft.canDocuments, isFalse);
      expect(draft.canArchive, isTrue);
    });

    test('le préavis donne le dernier jour : départ brut moins un jour', () {
      final notice = Lease.fromJson(_data('lease_notice'));
      expect(notice.phase, LeasePhase.notice);
      expect(notice.notice?.givenBy, NoticeGivenBy.tenant);
      expect(notice.notice?.departureOn, DateTime(2027, 1, 21));
      expect(notice.notice?.lastDay, DateTime(2027, 1, 20));
      expect(notice.canRenew, isFalse);
    });

    test('la prochaine révision suit la dernière révision d’un an', () {
      final view = LeaseView(
        lease: lease,
        history: LeaseTerm.list(
          apiObject('agency/leases/lease_terms')['data'],
          'historique',
        ),
      );
      expect(view.nextRevisionOn, DateTime(2027, 7));
      expect(view.history.first.inForce, isFalse);
      expect(view.history.first.endDate, DateTime(2026, 6, 30));
    });
  });

  group('régimes, composantes et champs', () {
    test(
      'un régime porte durées, plafond de dépôt et champs de juridiction',
      () {
        final regime = Regime.fromJson(_rows('regimes').first);
        expect(regime.currency, 'EUR');
        expect(regime.defaults.durationMonths, 36);
        expect(regime.defaults.depositCapMonths, 1);
        expect(regime.defaults.maximumDurationMonths, isNull);
        expect(regime.fields.map((f) => f.type), [
          JurisdictionFieldType.choice,
          JurisdictionFieldType.text,
          JurisdictionFieldType.boolean,
          JurisdictionFieldType.integer,
        ]);
        expect(regime.fields.first.options, ['irl']);
        expect(regime.fields[1].label, 'Trimestre de référence de l’IRL');
      },
    );

    test('les termes de composantes prennent le libellé français', () {
      final terms = [
        for (final row in _rows('lease_components')) TermOption.fromJson(row),
      ];
      expect(terms.map((t) => t.label), [
        'Loyer',
        'Charges',
        'Dépôt de garantie',
      ]);
      expect(terms.first.isRent, isTrue);
      expect(terms.last.isDeposit, isTrue);
    });

    test('un champ personnalisé sans options est toléré', () {
      final field = CustomField.fromJson(_rows('custom_fields').single);
      expect(field.type, CustomFieldType.text);
      expect(field.options, isEmpty);
      expect(field.required, isFalse);
    });
  });

  group('suivi : pièces, congés, assurance', () {
    test('une pièce retirée n’est plus active', () {
      final documents = [
        for (final row in _rows('documents')) LeaseDocument.fromJson(row),
      ];
      expect(documents.map((d) => d.isActive), [true, false]);
      expect(documents.first.kind, DocumentKind.diagnostic);
    });

    test('une demande de congé à traiter peut être accusée', () {
      final request = NoticeRequest.fromJson(_rows('notice_requests').first);
      expect(request.status, NoticeRequestStatus.submitted);
      expect(request.canAcknowledge, isTrue);
      expect(request.hasProof, isTrue);
      expect(request.earliestDepartureOn, DateTime(2027, 1, 21));
    });

    test('la couverture et l’attestation en attente se lisent', () {
      final overview = InsuranceOverview.fromJson(_data('insurance'));
      expect(overview.coverage, CoverageState.expiring);
      expect(overview.coverageEndsOn, DateTime(2026, 12, 31));
      expect(overview.submissions.single.isPending, isTrue);
      expect(overview.submissions.single.insurer, 'MAIF');
    });
  });

  group('brouillon de l’assistant', () {
    const unit = UnitOption(
      id: '01a1ef81-c300-7000-8000-0000000000c1',
      reference: 'A12',
      propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
      propertyName: 'Résidence Les Tilleuls',
    );
    const tenant = PartyOption(
      id: '01a1ef81-c500-7000-8000-0000000000e1',
      name: 'Awa Diallo',
      kind: 'person',
    );
    final regime = Regime.fromJson(_rows('regimes').first);
    final rent = TermOption.fromJson(_rows('lease_components')[0]);
    final deposit = TermOption.fromJson(_rows('lease_components')[2]);

    LeaseDraft complete() => LeaseDraft()
      ..units = [DraftUnit(unit: unit, isMain: true)]
      ..parties = [DraftParty(party: tenant, role: PartyRole.tenant)]
      ..terms = [
        DraftTerm(term: rent, amountText: '850,50', indexed: true),
        DraftTerm(term: deposit, amountText: '850'),
      ]
      ..startsOn = DateTime(2026, 12)
      ..chooseRegime(regime);

    test(
      'un brouillon complet est valide et les montants passent en mineur',
      () {
        final draft = complete();
        expect(draft.validate(), isEmpty);
        final body = draft.createBody();
        expect(body['starts_on'], '2026-12-01');
        expect(body['duration_months'], 36);
        final terms = body['terms']! as List<Object?>;
        expect((terms.first! as Map<String, Object?>)['amount'], 85050);
        expect((terms.last! as Map<String, Object?>)['amount'], 85000);
      },
    );

    test(
      'le dépôt au-delà du plafond du régime est signalé sous le montant',
      () {
        final draft = complete()..terms.last.amountText = '2000';
        expect(draft.validate().keys, contains('terms.1.amount'));
      },
    );

    test('lot principal, jour d’échéance et trimestre IRL sont contrôlés', () {
      final draft = complete()
        ..units = []
        ..dueDayText = '31'
        ..jurisdictionData = {'irl_reference_quarter': '2025/4'};
      expect(
        draft.validate().keys,
        containsAll([
          'units',
          'due_day',
          'jurisdiction_data.irl_reference_quarter',
        ]),
      );
    });

    test('un garant doit désigner un locataire du bail et un plafond', () {
      final draft = complete()
        ..parties = [
          ...complete().parties,
          DraftParty(
            party: const PartyOption(
              id: '01a1ef81-c500-7000-8000-0000000000e3',
              name: 'Mamadou Diallo',
              kind: 'person',
            ),
            role: PartyRole.guarantor,
          ),
        ];
      expect(
        draft.validate().keys,
        containsAll([
          'parties.1.guarantees_party_id',
          'parties.1.guarantee_limit_amount',
        ]),
      );
    });

    test('un bail signé n’envoie que note, paiement et champs perso', () {
      final lease = Lease.fromJson(_data('lease_signed'));
      final body = LeaseDraft.fromLease(lease).lightBody();
      expect(body.keys, {
        'lock_version',
        'note',
        'payment_method',
        'custom_fields',
      });
      expect(body['lock_version'], 4);
      expect(body['payment_method'], 'transfer');
    });

    test('la modification d’un brouillon renvoie les listes complètes', () {
      final lease = Lease.fromJson(_data('lease_draft'));
      final body = LeaseDraft.fromLease(lease)..chooseRegime(regime);
      final sent = body.updateBody();
      expect(sent['lock_version'], 1);
      expect(sent['units'], hasLength(1));
      expect(sent['terms'], hasLength(2));
    });
  });
}
