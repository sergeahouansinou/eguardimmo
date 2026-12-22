import 'dart:ui' show Size;

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'history_backend.dart';
import 'security_backend.dart' show settle;

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

const _pendingId = '0193a5e3-0000-7000-8000-0000000000a4';

List<Map<String, Object?>> _twoToPay() => [
  historyBooking(
    id: _pendingId,
    status: 'pending_payment',
    title: 'Villa avec jardin',
    city: 'Limeil-Brévannes',
    host: 'Bois Fleuri',
    from: 14,
    to: 21,
    nights: 7,
    total: 138600,
  ),
  historyBooking(
    id: '0193a5e3-0000-7000-8000-0000000000a5',
    status: 'pending_payment',
    title: 'Studio meublé',
    city: 'Champs-sur-Marne',
    host: 'Agence Mandat Sud',
    from: 30,
    to: 32,
    nights: 2,
    total: 24200,
  ),
];

void main() {
  testWidgets('reste à régler, cartes et échéance de chaque réservation', (
    tester,
  ) async {
    await openHistory(
      tester,
      RouteName.accountBookingsToPay,
      HistoryBackend(bookings: _twoToPay()),
    );
    expect(find.text('Réservations à payer'), findsOneWidget);
    expect(find.text('Reste à régler'), findsOneWidget);
    expect(find.text(_eur(162800)), findsOneWidget);
    expect(
      find.text('2 réservations · paiement à finaliser avant l’échéance'),
      findsOneWidget,
    );
    expect(find.text('Villa avec jardin'), findsOneWidget);
    expect(find.text('Studio meublé'), findsOneWidget);
    expect(find.text('Payer ${_eur(138600)}'), findsOneWidget);
    expect(find.text('Payer ${_eur(24200)}'), findsOneWidget);
    expect(find.textContaining('À finaliser avant le '), findsNWidgets(2));
    expect(find.textContaining('· 7 nuits'), findsOneWidget);
  });

  testWidgets('ne liste que les réservations à payer et non expirées', (
    tester,
  ) async {
    final expired = historyBooking(
      id: '0193a5e3-0000-7000-8000-0000000000a6',
      status: 'pending_payment',
      title: 'Loft expiré',
      from: 10,
      to: 12,
    )..['expires_at'] = hoursFromNow(-3);
    await openHistory(
      tester,
      RouteName.accountBookingsToPay,
      HistoryBackend(
        bookings: [
          ..._twoToPay().take(1),
          ...defaultBookings().skip(1),
          expired,
        ],
      ),
    );
    expect(find.text('Villa avec jardin'), findsOneWidget);
    expect(find.text('Loft expiré'), findsNothing);
    expect(find.text('Studio meublé'), findsNothing);
    expect(
      find.text('1 réservation · paiement à finaliser avant l’échéance'),
      findsOneWidget,
    );
  });

  testWidgets('« Payer » ouvre la feuille et dit que le paiement est fermé', (
    tester,
  ) async {
    final backend = HistoryBackend(bookings: _twoToPay());
    await openHistory(tester, RouteName.accountBookingsToPay, backend);
    await tapText(tester, 'Payer ${_eur(138600)}');
    expect(find.text('Paiement sécurisé'), findsOneWidget);
    expect(find.text('Mode de paiement'), findsOneWidget);
    expect(find.text('Carte bancaire'), findsOneWidget);
    expect(find.text('Prélèvement SEPA'), findsOneWidget);
    expect(
      find.text(
        'Le paiement en ligne de cette réservation n’est pas disponible pour le moment.',
      ),
      findsOneWidget,
    );
    final pay = tester.widget<PlancheButton>(
      find.widgetWithText(PlancheButton, 'Payer ${_eur(138600)}'),
    );
    expect(pay.onPressed, isNull);
    expect(backend.log.where((call) => call.method == 'POST'), isEmpty);
    await tapText(tester, 'Prélèvement SEPA');
    expect(tester.takeException(), isNull);
  });

  testWidgets('« Annuler » demande confirmation puis annule côté serveur', (
    tester,
  ) async {
    final backend = HistoryBackend(bookings: _twoToPay());
    await openHistory(tester, RouteName.accountBookingsToPay, backend);
    await tester.tap(find.widgetWithText(PlancheTextButton, 'Annuler').first);
    await settle(tester);
    expect(
      find.text(
        'Aucun paiement n’a été encaissé : l’annulation libère simplement les dates.',
      ),
      findsOneWidget,
    );
    await tapButton(tester, 'Annuler la réservation');
    expect(
      backend.calls('POST', '/marketplace/bookings/$_pendingId/cancel'),
      hasLength(1),
    );
    expect(find.text('Réservation annulée'), findsOneWidget);
    expect(find.text('Villa avec jardin'), findsNothing);
    expect(
      find.text('1 réservation · paiement à finaliser avant l’échéance'),
      findsOneWidget,
    );
  });

  testWidgets('rien à payer : état vide et lien vers l’historique', (
    tester,
  ) async {
    final app = await openHistory(
      tester,
      RouteName.accountBookingsToPay,
      HistoryBackend(),
    );
    await tapButton(tester, 'Annuler');
    expect(find.text('Rien à payer'), findsNothing);
    await tapButton(tester, 'Annuler la réservation');
    expect(find.text('Rien à payer'), findsOneWidget);
    expect(find.text('Toutes vos réservations sont réglées.'), findsOneWidget);
    await tapButton(tester, 'Voir l’historique');
    expect(app.router.current.name, RouteName.accountBookingHistory);
  });

  testWidgets('erreur serveur : message et « Réessayer »', (tester) async {
    await openHistory(
      tester,
      RouteName.accountBookingsToPay,
      HistoryBackend(
        bookingsFailure: problem(500, 'server_error', 'Erreur serveur.'),
      ),
    );
    expect(find.text('Erreur serveur.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(375, 812), 1.0),
    (const Size(320, 640), 1.0),
    (const Size(375, 812), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} px, texte ×$scale', (
      tester,
    ) async {
      await openHistory(
        tester,
        RouteName.accountBookingsToPay,
        HistoryBackend(bookings: _twoToPay()),
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Payer ${_eur(138600)}');
      expect(tester.takeException(), isNull);
    });
  }
}
