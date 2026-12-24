import 'package:eguardimmo/core/models/money.dart';
import 'package:eguardimmo/features/account/models/payment_history.dart';
import 'package:eguardimmo/features/account/models/visit_request.dart';
import 'package:eguardimmo/features/account/utils/history_dates.dart';
import 'package:eguardimmo/features/account/utils/money_totals.dart';
import 'package:eguardimmo/features/account/utils/payment_failure.dart';
import 'package:eguardimmo/features/sebook/models/booking.dart';
import 'package:eguardimmo/features/sebook/models/booking_filter.dart';
import 'package:eguardimmo/features/tenant/models/online_payment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/api_fixtures.dart';
import 'history_backend.dart';

List<Object?> _data(String name) => (apiObject(name)['data']! as List<Object?>);

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('demandes de visite', () {
    test('la réponse réelle se lit, annonce retirée comprise', () {
      final visits = [
        for (final json in _data('account/visit_requests'))
          VisitRequest.fromJson(json! as Map<String, Object?>),
      ];
      expect(visits, hasLength(3));
      expect(visits[0].status, VisitStatus.answered);
      expect(visits[0].listing?.city, 'Boissy-Saint-Léger');
      expect(visits[0].listing?.hostName, 'Bois Fleuri');
      expect(visits[0].listing?.price, const Money(82000, 'EUR'));
      expect(visits[1].status, VisitStatus.requested);
      expect(visits[1].message, isNull);
      expect(visits[2].listing?.available, isFalse);
      expect(visits[2].listing?.coverUrl, isNull);
    });

    test('un statut inconnu est refusé', () {
      final json = Map<String, Object?>.from(
        _data('account/visit_requests').first! as Map<String, Object?>,
      )..['status'] = 'archived';
      expect(() => VisitRequest.fromJson(json), throwsFormatException);
    });
  });

  group('paiements en ligne', () {
    final payments = [
      for (final json in _data('account/online_payments'))
        OnlinePayment.fromJson(json! as Map<String, Object?>),
    ];

    test('la réponse réelle se lit avec bail, motif et annulabilité', () {
      expect(payments.first.status, OnlinePaymentStatus.pending);
      expect(payments.first.cancellable, isTrue);
      expect(payments.first.leaseId, '01a1ef81-4fb4-70fa-a070-6b296b02b3e9');
      expect(payments[2].failureCode, 'insufficient_funds');
      expect(payments[2].cancellable, isFalse);
      expect(payments.last.confirmedAt, isNotNull);
      expect(payments.first.sheet, isNull);
      expect(payments.first.redirectUrl, isNull);
    });

    test('les filtres regroupent les statuts comme la planche', () {
      PaymentEntry entry(OnlinePayment payment) =>
          PaymentEntry(payment: payment, title: 't', place: 'p');
      final history = PaymentHistory(entries: payments.map(entry).toList());
      expect(history.filtered(PaymentFilter.all), hasLength(5));
      expect(history.filtered(PaymentFilter.succeeded), hasLength(1));
      expect(history.filtered(PaymentFilter.live), hasLength(2));
      expect(history.filtered(PaymentFilter.failed), hasLength(2));
    });

    test('les totaux : payé dans l’année et en cours, jamais mélangés', () {
      final history = PaymentHistory(
        entries: [
          for (final payment in payments)
            PaymentEntry(payment: payment, title: 't', place: 'p'),
        ],
      );
      expect(
        MoneyTotals.text(history.paidIn(2026), fallbackCurrency: 'EUR'),
        const Money(164000, 'EUR').text,
      );
      expect(
        MoneyTotals.text(history.paidIn(2025), fallbackCurrency: 'EUR'),
        const Money(0, 'EUR').text,
      );
      expect(
        MoneyTotals.text(history.inProgress, fallbackCurrency: 'EUR'),
        const Money(132000, 'EUR').text,
      );
      expect(
        MoneyTotals.text(const [
          Money(1000, 'EUR'),
          Money(5000, 'XOF'),
          Money(250, 'EUR'),
        ], fallbackCurrency: 'EUR'),
        '${const Money(1250, 'EUR').text} · ${const Money(5000, 'XOF').text}',
      );
    });

    test('un motif inconnu ne montre jamais le code technique', () {
      expect(
        PaymentFailure.message('insufficient_funds'),
        'Provision insuffisante sur le compte débité.',
      );
      expect(
        PaymentFailure.message('zz_code_inconnu'),
        'Le paiement n’a pas pu aboutir.',
      );
    });
  });

  group('réservations', () {
    final bookings = [
      for (final json in defaultBookings()) Booking.fromJson(json),
    ];

    test('aperçu de remboursement et montants détaillés', () {
      expect(bookings[0].refundPercent, 50);
      expect(bookings[0].refundEstimate, const Money(0, 'EUR'));
      expect(bookings[1].refundPercent, 100);
      expect(bookings[1].refundEstimate, const Money(27000, 'EUR'));
      expect(bookings[1].nightly, const Money(9000, 'EUR'));
      expect(bookings[1].subtotal, const Money(27000, 'EUR'));
      expect(bookings[2].refundPercent, isNull);
      expect(bookings[3].refund, const Money(23100, 'EUR'));
    });

    test('à payer : en attente de paiement et non expirée', () {
      final now = DateTime.now();
      expect(bookings[0].isPayable(now), isTrue);
      expect(bookings[1].isPayable(now), isFalse);
      expect(bookings[0].isPayable(now.add(const Duration(days: 3))), isFalse);
    });

    test('chaque filtre garde son statut', () {
      expect(
        [for (final b in bookings) BookingFilter.cancelled.accepts(b)],
        [false, false, false, true],
      );
      expect([
        for (final b in bookings) BookingFilter.all.accepts(b),
      ], everyElement(isTrue));
    });
  });

  group('dates', () {
    test('plage sur un mois, à cheval sur deux mois et deux années', () {
      expect(
        HistoryDates.range(DateTime(2026, 12, 19), DateTime(2026, 12, 26)),
        '19 – 26 déc. 2026',
      );
      expect(
        HistoryDates.range(DateTime(2026, 11, 28), DateTime(2026, 12, 2)),
        '28 nov. – 2 déc. 2026',
      );
      expect(
        HistoryDates.range(DateTime(2026, 12, 30), DateTime(2027, 1, 3)),
        '30 déc. 2026 – 3 janv. 2027',
      );
    });

    test('mois élidé, pluriels et échéance', () {
      expect(HistoryDates.ofMonth(DateTime(2026, 10, 1)), 'd’octobre 2026');
      expect(HistoryDates.ofMonth(DateTime(2026, 11, 1)), 'de novembre 2026');
      expect(HistoryDates.nights(1), '1 nuit');
      expect(HistoryDates.nights(7), '7 nuits');
      expect(HistoryDates.guests(1), '1 voyageur');
      expect(HistoryDates.reservations(2), '2 réservations');
      expect(
        HistoryDates.deadline(DateTime(2026, 11, 23, 18)),
        '23 nov. 2026 à 18 h 00',
      );
    });
  });
}
