import 'package:eguardimmo/features/agency/visits/listings/models/lead.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listing.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listing_draft.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listing_enums.dart';
import 'package:eguardimmo/features/agency/visits/listings/models/listings_page.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_draft.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_event.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_format.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_occurrence.dart';
import 'package:eguardimmo/features/agency/visits/models/visit_status.dart';
import 'package:eguardimmo/features/agency/visits/services/phone_dialer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/api_fixtures.dart';

Map<String, Object?> _data(String name) =>
    (apiObject('agency/visits/$name'))['data']! as Map<String, Object?>;

List<Map<String, Object?>> _rows(String name) => [
  for (final entry
      in (apiObject('agency/visits/$name'))['data']! as List<Object?>)
    entry! as Map<String, Object?>,
];

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('visite : occurrence et événement', () {
    test('une occurrence lit statut, durée, prospect, bien et lot', () {
      final visit = VisitOccurrence.fromJson(_rows('window_upcoming').first);
      expect(visit.eventId, '01a1ef81-7a00-7000-8000-0000000000e1');
      expect(visit.day, DateTime(2026, 11, 16));
      expect(visit.startTime, '14:30');
      expect(visit.status, VisitStatus.planned);
      expect(visit.durationMinutes, 45);
      expect(visit.who, 'Mme Koffi');
      expect(visit.place, 'Résidence Roy · A12');
      expect(visit.when, '14:30');
    });

    test('journée entière sans bien : pas de lieu, « Journée »', () {
      final visit = VisitOccurrence.fromJson(_rows('window_upcoming').last);
      expect(visit.allDay, isTrue);
      expect(visit.place, isNull);
      expect(visit.when, 'Journée');
    });

    test('l’ordre chronologique place l’heure puis l’identifiant', () {
      final visits = [
        for (final row in _rows('window_upcoming'))
          VisitOccurrence.fromJson(row),
      ]..sort((a, b) => b.compareInTime(a));
      expect(visits.first.eventId, endsWith('e3'));
    });

    test('un événement lit le compte rendu et son horodatage', () {
      final event = VisitEvent.fromJson(_data('event_done'));
      expect(event.status, VisitStatus.done);
      expect(event.report, startsWith('Très intéressée'));
      expect(event.reportedAt, isNotNull);
      expect(event.lockVersion, 5);
      expect(event.canConfirm, isFalse);
      expect(event.canCancel, isFalse);
      expect(event.canEdit, isTrue);
    });

    test('un événement planifié peut se confirmer et s’annuler', () {
      final event = VisitEvent.fromJson(_data('event_planned'));
      expect(event.canConfirm, isTrue);
      expect(event.canCancel, isTrue);
      expect(event.prospectPhone, '+229 01 97 00 00 00');
    });

    test('un événement annulé est figé', () {
      final event = VisitEvent.fromJson(_data('event_cancelled'));
      expect(event.isCancelled, isTrue);
      expect(event.canEdit, isFalse);
      expect(event.canConfirm, isFalse);
    });

    test('une visite sans statut (ancienne) vaut planifiée', () {
      final event = VisitEvent.fromJson(_data('event_all_day_no_prospect'));
      expect(event.status, VisitStatus.planned);
      expect(event.allDay, isTrue);
      expect(event.prospectName, isNull);
    });

    test('un statut inconnu est refusé', () {
      final json = {..._data('event_planned'), 'visit_status': 'maybe'};
      expect(() => VisitEvent.fromJson(json), throwsFormatException);
    });

    test('un champ du mauvais type est refusé', () {
      final json = {..._data('event_planned'), 'lock_version': '3'};
      expect(() => VisitEvent.fromJson(json), throwsFormatException);
    });
  });

  group('visite : saisie', () {
    final day = DateTime(2026, 12, 28);

    test('le titre compose prospect et lot', () {
      final draft = VisitDraft(
        prospectName: 'Mme Koffi',
        day: day,
        placeLabel: 'A12',
      );
      expect(draft.title, 'Visite — Mme Koffi — A12');
    });

    test('le titre reste sous 120 caractères en raccourcissant le nom', () {
      final draft = VisitDraft(
        prospectName: 'N' * 120,
        day: day,
        placeLabel: 'A12',
      );
      expect(draft.title.length, lessThanOrEqualTo(120));
      expect(draft.title, endsWith('… — A12'));
    });

    test('le corps de création porte kind=visit et les champs prospect', () {
      final json = VisitDraft(
        prospectName: 'Mme Koffi',
        prospectPhone: '0700000000',
        day: day,
        time: '14:30',
        durationMinutes: 45,
        reminderMinutes: 1440,
        propertyId: '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee',
        unitId: '01a1ef81-5100-7000-8000-0000000000a1',
        placeLabel: 'A12',
        notes: ' Apporter les clés ',
      ).toJson(creation: true);
      expect(json['kind'], 'visit');
      expect(json['starts_on'], '2026-12-28');
      expect(json['start_time'], '14:30');
      expect(json['duration_minutes'], 45);
      expect(json['reminder_offset_minutes'], 1440);
      expect(json['prospect_phone'], '0700000000');
      expect(json['prospect_email'], isNull);
      expect(json['notes'], 'Apporter les clés');
      expect(json.containsKey('lock_version'), isFalse);
    });

    test('journée entière : ni heure ni durée, version envoyée en édition', () {
      final json = VisitDraft(
        prospectName: 'Mme Koffi',
        day: day,
        durationMinutes: 45,
      ).toJson(lockVersion: 7);
      expect(json['start_time'], isNull);
      expect(json['duration_minutes'], isNull);
      expect(json['lock_version'], 7);
      expect(json.containsKey('kind'), isFalse);
    });

    test('un identifiant de bien qui n’est pas un UUID est refusé', () {
      expect(
        () => VisitDraft(
          prospectName: 'X',
          day: day,
          propertyId: '../secret',
        ).toJson(),
        throwsFormatException,
      );
    });

    test('les contrôles signalent nom, e-mail, date, notes', () {
      final errors = VisitRules.check(
        name: ' ',
        phone: '',
        email: 'pas-un-mail',
        notes: 'a<b',
        day: null,
      );
      expect(errors.keys, {
        'prospect_name',
        'prospect_email',
        'starts_on',
        'notes',
      });
      expect(
        VisitRules.check(
          name: 'Mme Koffi',
          phone: '0700',
          email: 'koffi@exemple.fr',
          notes: '',
          day: day,
        ),
        isEmpty,
      );
    });

    test('durées et plage horaire', () {
      expect(VisitChoices.duration(45), '45 min');
      expect(VisitChoices.duration(60), '1 h');
      expect(VisitChoices.duration(90), '1 h 30');
      expect(VisitFormat.timeRange('14:30', 45), '14:30 – 15:15');
      expect(VisitFormat.timeRange('23:30', 90), '23:30 · 1 h 30');
      expect(VisitFormat.timeRange(null, null), 'Journée entière');
      expect(
        VisitFormat.dayLong(DateTime(2026, 12, 28)),
        'Lundi 28 décembre 2026',
      );
    });

    test('un numéro est ramené à des chiffres avant l’appel', () {
      expect(PhoneDialer.normalize('+229 01 97 00 00 00'), '+2290197000000');
      expect(PhoneDialer.normalize('01.97.00.00.00'), '0197000000');
      expect(PhoneDialer.normalize('tel:123;rm'), isNull);
      expect(PhoneDialer.normalize('12'), isNull);
    });
  });

  group('demandes reçues du marché', () {
    test('une demande lit annonce, créneau, demandeur et statut', () {
      final lead = Lead.fromJson(_rows('leads').first);
      expect(lead.isNew, isTrue);
      expect(lead.listingName, 'Studio lumineux');
      expect(lead.requestedSlot, 'Samedi matin');
      expect(lead.requesterName, 'Marie K.');
      expect(lead.eventId, isNull);
      expect(lead.excerpt, startsWith('Bonjour, je souhaite'));
      expect(lead.excerpt!.length, lessThanOrEqualTo(90));
    });

    test('annonce sans titre et sans message : repli sur la référence', () {
      final lead = Lead.fromJson(_rows('leads').last);
      expect(lead.status, LeadStatus.answered);
      expect(lead.listingName, 'Annonce abcdefghjkmn');
      expect(lead.excerpt, isNull);
      expect(lead.eventId, isNotNull);
      expect(lead.answeredAt, isNotNull);
    });

    test('un statut inconnu est refusé', () {
      expect(
        () => Lead.fromJson({..._rows('leads').first, 'status': 'archived'}),
        throwsFormatException,
      );
    });
  });

  group('annonces', () {
    test('une annonce publiée lit prix, dépôt, ville et équipements', () {
      final listing = Listing.fromJson(_data('listing_published'));
      expect(listing.isPublished, isTrue);
      expect(listing.price?.minor, 25000);
      expect(listing.price?.currency, 'XOF');
      expect(listing.deposit?.minor, 50000);
      expect(listing.city?.name, 'Cotonou');
      expect(listing.amenities, [Amenity.wifi, Amenity.kitchen]);
      expect(listing.priceText, contains('par nuit'));
      expect(listing.where, 'Cotonou · Haie Vive');
      expect(listing.isComplete, isTrue);
    });

    test('un brouillon incomplet liste les champs manquants', () {
      final listing = Listing.fromJson(_data('listing_draft_incomplete'));
      expect(listing.name, 'Annonce sans titre');
      expect(listing.price, isNull);
      expect(listing.kind, ListingKind.longTerm);
      expect(listing.canPublish, isTrue);
      expect(listing.missingForPublication, [
        'title',
        'price_minor',
        'city_id',
        'capacity',
      ]);
      expect(
        MissingField.sentence(listing.missingForPublication),
        'le titre, le prix, la ville et la capacité d’accueil',
      );
    });

    test('une unité de prix incohérente avec le type est refusée', () {
      expect(
        () => Listing.fromJson({
          ..._data('listing_published'),
          'price_unit': 'month',
        }),
        throwsFormatException,
      );
    });

    test('un équipement inconnu est refusé', () {
      expect(
        () => Listing.fromJson({
          ..._data('listing_published'),
          'amenities': ['jacuzzi'],
        }),
        throwsFormatException,
      );
    });

    test('l’aperçu lit lignes, compteurs, indicateurs et pagination', () {
      final page = ListingsPage.fromJson(
        apiObject('agency/visits/listings_overview'),
      );
      expect(page.rows, hasLength(2));
      expect(page.rows.first.leads.total, 3);
      expect(page.rows.first.leads.fresh, 2);
      expect(page.counts.of(ListingView.draft), 1);
      expect(page.kpis.leadsNew, 2);
      expect(page.hasMore, isTrue);
      expect(page.total, 3);
    });

    test(
      'le corps de création envoie le type et le prix en unités mineures',
      () {
        final json = const ListingDraft(
          kind: ListingKind.shortStay,
          category: ListingCategory.studio,
          cancellationPolicy: CancellationPolicy.strict,
          title: 'Studio',
          priceMinor: 25000,
          capacity: 2,
          amenities: [Amenity.wifi, Amenity.pool],
          minNights: 3,
        ).toJson(creation: true);
        expect(json['kind'], 'short_stay');
        expect(json['price_minor'], 25000);
        expect(json['amenities'], ['wifi', 'pool']);
        expect(json['min_nights'], 3);
        expect(json['cancellation_policy'], 'strict');
        expect(json.containsKey('lock_version'), isFalse);
      },
    );

    test('en modification : version envoyée, type absent, nuits minimum seulement en séjour court', () {
      final json = const ListingDraft(
        kind: ListingKind.longTerm,
        category: ListingCategory.apartment,
        cancellationPolicy: CancellationPolicy.moderate,
      ).toJson(lockVersion: 2);
      expect(json['lock_version'], 2);
      expect(json.containsKey('kind'), isFalse);
      expect(json.containsKey('min_nights'), isFalse);
    });

    test('les contrôles bornent titre, montants et nombres', () {
      final errors = ListingRules.check(
        title: 'T' * 121,
        description: '<b>',
        neighbourhood: '',
        priceInvalid: true,
        priceMinor: null,
        depositInvalid: false,
        depositMinor: 200000000,
        capacity: 51,
        areaM2: 0,
        rooms: null,
        minNights: 400,
        shortStay: true,
      );
      expect(errors.keys, {
        'title',
        'description',
        'price_minor',
        'deposit_minor',
        'capacity',
        'area_m2',
        'min_nights',
      });
    });
  });
}
