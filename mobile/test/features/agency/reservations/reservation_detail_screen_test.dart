import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/reservations_api.dart';
import 'support/reservations_harness.dart';
import 'support/reservations_text.dart';

void main() {
  testWidgets('une réservation confirmée montre séjour, prix et règles', (
    tester,
  ) async {
    await openReservation(tester);
    expect(find.text('Réservation'), findsOneWidget);
    expect(find.text('Résidence Les Palmiers · A12'), findsOneWidget);
    expect(find.text('SB-2026-000089 · Boissy-Saint-Léger'), findsOneWidget);
    expect(find.text('Confirmée'), findsWidgets);
    expect(find.text('Paiement en attente'), findsNothing);
    expect(find.text('Arrivée'), findsOneWidget);
    expect(find.text('Départ'), findsOneWidget);
    expect(find.text('Durée'), findsOneWidget);
    expect(find.text('3 nuits'), findsOneWidget);
    expect(find.text('2 personnes'), findsOneWidget);
    expect(find.text('Mehdi'), findsOneWidget);
    expect(find.text('3 nuits × ${eur(15000)}'), findsOneWidget);
    expect(find.text('Frais de service (8 %)'), findsOneWidget);
    expect(find.text(eur(48600)), findsWidgets);
    expect(find.text('Réglé le 13 nov. 2026'), findsOneWidget);
    expect(find.text('Politique d’annulation · Modérée'), findsOneWidget);
    expect(find.text('Réservation créée'), findsOneWidget);
    expect(find.text('Paiement reçu'), findsOneWidget);
    expect(find.text('Marquer comme payé'), findsNothing);
    expect(find.text('Annuler la réservation'), findsOneWidget);
  });

  testWidgets('une réservation agence en attente propose l’encaissement', (
    tester,
  ) async {
    await openReservation(tester, id: pendingAgencyId);
    expect(find.text('Paiement en attente'), findsWidgets);
    expect(find.text('À régler'), findsOneWidget);
    expect(find.text('Marquer comme payé'), findsOneWidget);
    expect(find.text('Annuler la réservation'), findsOneWidget);
  });

  testWidgets(
    'une réservation voyageur en attente ne peut pas être encaissée',
    (tester) async {
      await openReservation(tester, id: pendingTravelerId);
      expect(find.text('Paiement en attente'), findsWidgets);
      expect(find.text('Marquer comme payé'), findsNothing);
      expect(find.text('Annuler la réservation'), findsOneWidget);
    },
  );

  testWidgets('une réservation annulée affiche le remboursement sans actions', (
    tester,
  ) async {
    await openReservation(tester, id: cancelledId);
    expect(find.text('Réservation annulée'), findsWidgets);
    expect(find.text('Motif'), findsOneWidget);
    expect(find.text('Demande du voyageur'), findsWidgets);
    expect(find.text('${eur(19440)} (100 %)'), findsOneWidget);
    expect(find.text('Annuler la réservation'), findsNothing);
    expect(find.text('Marquer comme payé'), findsNothing);
  });

  testWidgets('une réservation terminée n’offre aucune action', (tester) async {
    await openReservation(tester, id: completedId);
    expect(find.text('Terminée'), findsWidgets);
    expect(find.text('Annuler la réservation'), findsNothing);
    expect(find.text('Marquer comme payé'), findsNothing);
  });

  testWidgets('marquer comme payé confirme puis recharge la fiche', (
    tester,
  ) async {
    final server = ReservationsApi();
    server.script['GET /bookings/$pendingAgencyId'] = [
      reservationsFixture('detail_pending_agency'),
      reservationsFixture('paid'),
    ];
    final (_, api) = await openReservation(
      tester,
      server: server,
      id: pendingAgencyId,
    );
    await tapText(tester, 'Marquer comme payé');
    expect(api.writesTo('/mark-paid'), hasLength(1));
    expect(
      find.text('Paiement enregistré, réservation confirmée'),
      findsOneWidget,
    );
    expect(find.text('Marquer comme payé'), findsNothing);
    expect(find.text('Paiement reçu'), findsOneWidget);
  });

  testWidgets('un refus 409 à l’encaissement est affiché', (tester) async {
    final server = ReservationsApi();
    server.script['POST /bookings/$pendingAgencyId/mark-paid'] = [
      reservationsProblem('problem_not_confirmable', 409),
    ];
    await openReservation(tester, server: server, id: pendingAgencyId);
    await tapText(tester, 'Marquer comme payé');
    expect(
      find.text(
        'Cette réservation ne peut plus être confirmée : le délai de paiement '
        'est dépassé ou elle est annulée.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'la feuille d’annulation propose motifs, règle et remboursement',
    (tester) async {
      await openReservation(tester);
      await tapText(tester, 'Annuler la réservation');
      expect(find.text('Demande du voyageur'), findsOneWidget);
      expect(find.text('Hébergement indisponible'), findsOneWidget);
      expect(find.text('Autre motif'), findsOneWidget);
      expect(find.text('Règle appliquée'), findsOneWidget);
      expect(find.text('Arrivée dans 14 jours · 100 %'), findsOneWidget);
      expect(find.text('Remboursement voyageur'), findsOneWidget);
      expect(find.text(eur(48600)), findsWidgets);
      await tapText(tester, 'Retour');
      expect(find.text('Règle appliquée'), findsNothing);
      expect(
        ReservationsApi().writes,
        isEmpty,
        reason: 'rien n’est envoyé sans confirmation',
      );
    },
  );

  testWidgets('annuler le séjour envoie le motif choisi puis recharge', (
    tester,
  ) async {
    final server = ReservationsApi();
    server.script['GET /bookings/$confirmedId'] = [
      reservationsFixture('detail_confirmed'),
      reservationsFixture('cancelled'),
    ];
    final (_, api) = await openReservation(tester, server: server);
    await tapText(tester, 'Annuler la réservation');
    await tapText(tester, 'Hébergement indisponible');
    await tapText(tester, 'Annuler le séjour');
    final posts = api.writesTo('/cancel');
    expect(posts, hasLength(1));
    expect(api.bodyOf(posts.single), {'reason': 'unit_unavailable'});
    expect(find.text('Réservation annulée'), findsWidgets);
    expect(find.text('Annuler la réservation'), findsNothing);
  });

  testWidgets('un refus 409 à l’annulation est affiché', (tester) async {
    final server = ReservationsApi();
    server.script['POST /bookings/$confirmedId/cancel'] = [
      reservationsProblem('problem_not_cancellable', 409),
    ];
    await openReservation(tester, server: server);
    await tapText(tester, 'Annuler la réservation');
    await tapText(tester, 'Annuler le séjour');
    expect(
      find.text(
        'Cette réservation ne peut plus être annulée : elle est déjà annulée '
        'ou terminée, ou le séjour a commencé.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('une fiche introuvable affiche le message du serveur', (
    tester,
  ) async {
    final server = ReservationsApi();
    server.script['GET /bookings/$confirmedId'] = [
      reservationsProblem('problem_not_found', 404),
    ];
    await openReservation(tester, server: server);
    expect(find.text('Cette réservation n\'existe pas.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('une fiche en panne se recharge', (tester) async {
    final server = ReservationsApi();
    server.script['GET /bookings/$confirmedId'] = [networkFailure()];
    await openReservation(tester, server: server);
    await tapText(tester, 'Réessayer');
    expect(find.text('Résidence Les Palmiers · A12'), findsOneWidget);
  });

  testWidgets('l’icône calendrier ouvre le calendrier', (tester) async {
    final (app, _) = await openReservation(tester);
    await tester.tap(find.byTooltip('Voir dans le calendrier'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyReservationCalendar);
  });

  testWidgets('un identifiant invalide renvoie à l’accueil sans appel réseau', (
    tester,
  ) async {
    final (app, api) = await openReservation(tester, id: 'pas-un-uuid');
    expect(app.router.current.name, RouteName.explore);
    expect(api.reads.any((c) => c.path.contains('pas-un-uuid')), isFalse);
    expect(find.text('Résidence Les Palmiers · A12'), findsNothing);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await openReservation(
      tester,
      id: pendingAgencyId,
      size: const Size(320, 3600),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Marquer comme payé'), findsOneWidget);
  });
}
