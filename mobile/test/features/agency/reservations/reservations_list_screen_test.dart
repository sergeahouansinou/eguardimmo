import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/reservations_api.dart';
import 'support/reservations_harness.dart';
import 'support/reservations_text.dart';

Future<void> chooseStatus(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la liste montre titre, chiffres du jour, revenu et séjours', (
    tester,
  ) async {
    await openReservations(tester);
    expect(find.text('Réservations'), findsOneWidget);
    expect(find.text('Arrivées aujourd’hui'), findsOneWidget);
    expect(find.text('Départs aujourd’hui'), findsOneWidget);
    expect(find.text('À payer'), findsOneWidget);
    expect(find.text('En séjour'), findsOneWidget);
    expect(find.text('Revenu du mois · nov. 2026'), findsOneWidget);
    expect(find.text(eur(81000)), findsOneWidget);
    expect(find.text('Voyageur, référence, hébergement…'), findsOneWidget);
    expect(find.text('Aïcha · 2 voyageurs'), findsOneWidget);
    expect(find.text('Yanis · 1 voyageur'), findsOneWidget);
    expect(find.text('SB-2026-000094'), findsOneWidget);
    expect(find.text('Studio meublé Boissy'), findsNWidgets(2));
    expect(find.text('22 nov. → 25 nov. · 3 nuits'), findsOneWidget);
    expect(find.text(eur(29160)), findsOneWidget);
    expect(find.text('Confirmée'), findsNWidgets(3));
    expect(find.text('Paiement en attente'), findsNWidgets(2));
    expect(find.text('Terminée'), findsOneWidget);
    expect(find.text('Annulée'), findsOneWidget);
    expect(
      find.text('Remboursé ${eur(19440)} (annulation voyageur)'),
      findsOneWidget,
    );
  });

  testWidgets(
    'les quatre chiffres comptent arrivées, départs, à payer, séjour',
    (tester) async {
      await openReservations(tester);
      for (final (label, value) in [
        ('Arrivées aujourd’hui', '1'),
        ('Départs aujourd’hui', '1'),
        ('À payer', '2'),
        ('En séjour', '1'),
      ]) {
        expect(
          find.bySemanticsLabel('$label : $value'),
          findsOneWidget,
          reason: label,
        );
      }
    },
  );

  testWidgets('le sélecteur propose les cinq statuts de la planche', (
    tester,
  ) async {
    await openReservations(tester);
    await tester.tap(find.byTooltip('Filtrer par statut'));
    await tester.pumpAndSettle();
    for (final label in [
      'Tout',
      'En attente',
      'Confirmée',
      'Terminée',
      'Annulée',
    ]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
  });

  testWidgets('le filtre En attente ne garde que les paiements à venir', (
    tester,
  ) async {
    await openReservations(tester);
    await chooseStatus(tester, 'En attente');
    expect(find.text('Thomas · 5 voyageurs'), findsOneWidget);
    expect(find.text('Karim · 4 voyageurs'), findsOneWidget);
    expect(find.text('Aïcha · 2 voyageurs'), findsNothing);
    await chooseStatus(tester, 'Annulée');
    expect(find.text('Sophie · 2 voyageurs'), findsOneWidget);
    expect(find.text('Thomas · 5 voyageurs'), findsNothing);
    await chooseStatus(tester, 'Tout');
    expect(find.text('Thomas · 5 voyageurs'), findsOneWidget);
  });

  testWidgets('la recherche trouve par voyageur, référence et hébergement', (
    tester,
  ) async {
    await openReservations(tester);
    await tester.enterText(find.byType(TextField), 'léa');
    await tester.pumpAndSettle();
    expect(find.text('Léa · 2 voyageurs'), findsOneWidget);
    expect(find.text('Aïcha · 2 voyageurs'), findsNothing);
    await tester.enterText(find.byType(TextField), '000096');
    await tester.pumpAndSettle();
    expect(find.text('Thomas · 5 voyageurs'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'villa');
    await tester.pumpAndSettle();
    expect(find.text('Thomas · 5 voyageurs'), findsOneWidget);
    expect(find.text('Karim · 4 voyageurs'), findsOneWidget);
    expect(find.text('Léa · 2 voyageurs'), findsNothing);
  });

  testWidgets(
    'la feuille de filtres choisit un hébergement puis réinitialise',
    (tester) async {
      await openReservations(tester);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les réservations'), findsOneWidget);
      expect(find.text('Hébergement'), findsOneWidget);
      expect(find.text('Tous'), findsOneWidget);
      await tester.tap(find.text('Tous'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Villa avec jardin').last);
      await tester.tap(find.text('Villa avec jardin').last);
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('Thomas · 5 voyageurs'), findsOneWidget);
      expect(find.text('Aïcha · 2 voyageurs'), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Filtres')),
        isSemantics(isSelected: true),
      );
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Réinitialiser'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('Aïcha · 2 voyageurs'), findsOneWidget);
    },
  );

  testWidgets('une recherche sans résultat l’annonce', (tester) async {
    await openReservations(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucune réservation trouvée'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou vos filtres.'),
      findsOneWidget,
    );
  });

  testWidgets('une liste vide affiche l’état vide', (tester) async {
    await openReservations(
      tester,
      server: ReservationsApi()..list = reservationsFixture('list_empty'),
    );
    expect(find.text('Aucune réservation'), findsOneWidget);
    expect(find.text('Revenu du mois · nov. 2026'), findsNothing);
  });

  testWidgets('une liste en panne propose de réessayer', (tester) async {
    final server = ReservationsApi();
    server.script['GET /bookings'] = [networkFailure()];
    await openReservations(tester, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Aïcha · 2 voyageurs'), findsNothing);
    await tapText(tester, 'Réessayer');
    expect(find.text('Aïcha · 2 voyageurs'), findsOneWidget);
  });

  testWidgets('un refus du serveur est affiché avec son message', (
    tester,
  ) async {
    final server = ReservationsApi();
    server.script['GET /bookings'] = [
      reservationsProblem('problem_role_forbidden', 403),
    ];
    await openReservations(tester, server: server);
    expect(find.text('Votre rôle ne permet pas cette action.'), findsOneWidget);
  });

  testWidgets('toucher une réservation ouvre sa fiche', (tester) async {
    final (app, api) = await openReservations(tester);
    await tapText(tester, 'Mehdi · 2 voyageurs');
    expect(app.router.current.name, RouteName.agencyReservation);
    expect(find.text('Réservation'), findsOneWidget);
    expect(
      api.reads.any((c) => c.path.endsWith('/bookings/$confirmedId')),
      isTrue,
    );
  });

  testWidgets('le bouton + ouvre la saisie et l’icône le calendrier', (
    tester,
  ) async {
    final (app, _) = await openReservations(tester);
    await tester.tap(find.byTooltip('Nouvelle réservation'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyReservationNew);
    app.router.navigator!.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Vue calendrier'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyReservationCalendar);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await openReservations(tester, size: const Size(320, 2400), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Aïcha · 2 voyageurs'), findsOneWidget);
  });
}
