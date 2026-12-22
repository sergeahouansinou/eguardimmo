import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_calendar.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_filter.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_form_values.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_quote.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_stats.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_status.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_text_parser.dart';
import 'package:eguardimmo/features/agency/reservations/models/reservation_unit.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/reservations_api.dart';
import 'support/reservations_text.dart';

final today = DateTime(2026, 11, 22);

List<Reservation> reservations() {
  final list = reservationsFixture('list')! as Map<String, Object?>;
  return [
    for (final item in list['data']! as List<Object?>)
      Reservation.fromJson(item! as Map<String, Object?>),
  ];
}

ReservationUnit unit({int capacity = 2, int minor = 9000}) => ReservationUnit(
  ref: boissyRef,
  title: 'Studio meublé Boissy',
  capacity: capacity,
  nightly: Money(minor, 'EUR'),
  minNights: 1,
  cancellationPolicy: 'moderate',
);

ReservationFormValues values({
  String firstName = 'Aïcha',
  String lastName = 'Bamba',
  String email = 'aicha@example.com',
  String price = '90',
  String phone = '',
  DateTime? checkIn,
  DateTime? checkOut,
  int guests = 2,
}) => ReservationFormValues(
  unit: unit(),
  guests: guests,
  firstName: firstName,
  lastName: lastName,
  email: email,
  phone: phone,
  price: price,
  checkIn: checkIn ?? DateTime(2026, 11, 27),
  checkOut: checkOut ?? DateTime(2026, 11, 29),
);

void main() {
  group('lecture de la réponse du serveur', () {
    test('la liste est lue avec statuts, sources et montants', () {
      final all = reservations();
      expect(all, hasLength(7));
      expect(all.first.reference, 'SB-2026-000094');
      expect(all.first.source, ReservationSource.agency);
      expect(all.first.total.minor, 29160);
      expect(all.first.checkIn, DateTime(2026, 11, 22));
      expect(all[2].status, ReservationStatus.pendingPayment);
      expect(
        all.last.refundNote,
        'Remboursé ${eur(19440)} (annulation voyageur)',
      );
    });

    test('la fiche porte les règles d’annulation', () {
      final data =
          (reservationsFixture('detail_confirmed')!
              as Map<String, Object?>)['data']!;
      final r = Reservation.fromJson(data as Map<String, Object?>);
      expect(r.cancellation?.cancellable, isTrue);
      expect(r.cancellation?.rules.single.minDays, 5);
      expect(r.cancellation?.appliedRule?.percent, 100);
      expect(r.canCancel, isTrue);
    });

    test('le devis est lu avec son conflit éventuel', () {
      final data =
          (reservationsFixture('quote_conflict')!
              as Map<String, Object?>)['data']!;
      final quote = ReservationQuote.fromJson(data as Map<String, Object?>);
      expect(quote.available, isFalse);
      expect(quote.conflictReference, 'SB-2026-000094');
      expect(quote.total.minor, 19440);
    });

    test('une réponse tronquée est refusée au lieu d’être devinée', () {
      expect(
        () => Reservation.fromJson(const {'id': 'x'}),
        throwsFormatException,
      );
    });
  });

  group('chiffres du jour', () {
    test('arrivées, départs, à payer, séjours et revenu du mois', () {
      final stats = ReservationStats.of(reservations(), today);
      expect(stats.arrivalsToday, 1);
      expect(stats.departuresToday, 1);
      expect(stats.toPay, 2);
      expect(stats.inStay, 1);
      expect(stats.monthRevenue?.minor, 29160 + 27540 + 24300);
    });

    test('le revenu est absent si les devises diffèrent', () {
      final all = reservations();
      final mixed = [
        ...all,
        Reservation.fromJson({
          ...((reservationsFixture('detail_confirmed')!
                  as Map<String, Object?>)['data']!
              as Map<String, Object?>),
          'total': {'amount': 100, 'currency': 'XOF'},
        }),
      ];
      expect(ReservationStats.of(mixed, today).monthRevenue, isNull);
    });
  });

  group('calendrier', () {
    final month = ReservationMonth.of(today);

    test('novembre 2026 commence un dimanche : six lignes de sept jours', () {
      expect(month.leadingBlanks, 6);
      expect(month.daysInMonth, 30);
      expect(month.cellCount, 42);
    });

    test('un séjour couvre l’arrivée mais pas le jour du départ', () {
      final all = reservations();
      expect(month.staysOn(all, DateTime(2026, 11, 22)), hasLength(1));
      expect(
        month.staysOn(all, DateTime(2026, 11, 22)).single.travelerFirstName,
        'Aïcha',
      );
      expect(
        month.staysOn(all, DateTime(2026, 11, 21)).single.reference,
        'SB-2026-000093',
      );
    });

    test(
      'les points ignorent les annulées, les séjours du mois les comptent',
      () {
        final all = reservations();
        expect(month.dotsOn(all, DateTime(2026, 12, 7)), hasLength(1));
        expect(month.staysInMonth(all), 4);
        expect(month.shifted(1).staysInMonth(all), 3);
      },
    );

    test('la navigation reste entre 2024 et 2030', () {
      expect(ReservationMonth(DateTime(2024)).hasPrevious, isFalse);
      expect(ReservationMonth(DateTime(2030, 12)).hasNext, isFalse);
      expect(month.hasPrevious && month.hasNext, isTrue);
    });
  });

  group('filtre', () {
    test('statut, hébergement et recherche se cumulent', () {
      final all = reservations();
      const pending = ReservationFilter(
        status: ReservationStatus.pendingPayment,
      );
      expect(pending.apply(all), hasLength(2));
      expect(pending.copyWith(query: 'karim').apply(all), hasLength(1));
      expect(
        const ReservationFilter(unitRef: 'defghjkmnpqr').apply(all),
        hasLength(2),
      );
      expect(
        const ReservationFilter(query: '  BOISSY ').apply(all),
        hasLength(3),
      );
    });

    test('copyWith peut effacer l’hébergement', () {
      const filter = ReservationFilter(unitRef: 'abc');
      expect(filter.copyWith(unitRef: null).unitRef, isNull);
      expect(filter.copyWith(query: 'x').unitRef, 'abc');
    });
  });

  group('validation de la saisie', () {
    test('une saisie complète est valide et prête à envoyer', () {
      final draft = values().draft(today);
      expect(draft, isNotNull);
      expect(draft!.toJson()['nightly_price_minor'], isNull);
      expect(values().errors(today), isEmpty);
    });

    test('un prix différent de l’annonce est transmis en unités mineures', () {
      expect(values(price: '120,50').draft(today)!.nightlyMinor, 12050);
    });

    test('les erreurs suivent l’ordre de la planche', () {
      expect(
        values(firstName: ' ').message(today),
        'Renseignez le prénom, le nom et une adresse e-mail valide.',
      );
      expect(
        values(email: 'pas-un-mail').message(today),
        'Renseignez le prénom, le nom et une adresse e-mail valide.',
      );
      expect(
        values(checkIn: DateTime(2026, 11, 20)).message(today),
        'La date d’arrivée ne peut pas être antérieure à aujourd’hui.',
      );
      expect(
        values(checkOut: DateTime(2026, 11, 27)).message(today),
        'Le départ doit être postérieur à l’arrivée.',
      );
      expect(
        values(price: '0').message(today),
        'Indiquez un prix par nuit supérieur à zéro.',
      );
      expect(
        values(price: '').message(today),
        'Indiquez un prix par nuit supérieur à zéro.',
      );
      expect(
        values(phone: 'abc').message(today),
        'Indiquez un numéro de téléphone valide.',
      );
      expect(
        values(checkIn: DateTime(2028, 12, 1)).message(today),
        'La date d’arrivée doit être dans moins de deux ans.',
      );
    });

    test('sans dates, ni devis ni brouillon', () {
      final empty = ReservationFormValues(unit: unit(), guests: 2);
      expect(empty.canQuote, isFalse);
      expect(empty.quoteDraft(today), isNull);
      expect(
        empty.errors(today)[ReservationField.checkIn],
        'Choisissez la date d’arrivée.',
      );
      expect(
        empty.errors(today)[ReservationField.checkOut],
        'Choisissez la date de départ.',
      );
    });

    test('les clés du serveur retrouvent leur champ', () {
      expect(ReservationField.fromServer('email'), ReservationField.email);
      expect(ReservationField.fromServer('check_in'), ReservationField.checkIn);
      expect(ReservationField.fromServer('inconnu'), isNull);
    });

    test('l’empreinte change quand la saisie change', () {
      final a = values().draft(today)!.fingerprint;
      expect(values().draft(today)!.fingerprint, a);
      expect(values(lastName: 'Koné').draft(today)!.fingerprint, isNot(a));
    });
  });

  group('lecture d’un message collé', () {
    test('dates françaises ou ISO et nombre de voyageurs', () {
      final hints = ReservationTextParser.parse(
        'Du 27/11/2026 au 2026-11-29, 3 personnes',
      );
      expect(hints.checkIn, DateTime(2026, 11, 27));
      expect(hints.checkOut, DateTime(2026, 11, 29));
      expect(hints.guests, 3);
      expect(hints.found, 3);
    });

    test('une date impossible ou un texte vide ne donne rien', () {
      expect(ReservationTextParser.parse('31/02/2026').found, 0);
      expect(ReservationTextParser.parse('bonjour').found, 0);
    });

    test('ce week-end va du vendredi au dimanche', () {
      final (friday, sunday) = ReservationTextParser.weekend(today);
      expect(friday, DateTime(2026, 11, 27));
      expect(sunday, DateTime(2026, 11, 29));
      final (same, _) = ReservationTextParser.weekend(DateTime(2026, 11, 27));
      expect(same, DateTime(2026, 11, 27));
    });
  });
}
