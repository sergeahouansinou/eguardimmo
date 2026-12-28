import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'history_backend.dart';
import 'security_backend.dart' show settle;

String _eur(int minor) => Formatters.money(minor, currency: 'EUR');

const _confirmedId = '0193a5e3-0000-7000-8000-0000000000a3';

void main() {
  testWidgets('la recherche reste fixe, hors du défilement', (tester) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(),
    );
    expect(find.byType(PlancheSearchField), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(PlancheSearchField),
        matching: find.byType(Scrollable),
      ),
      findsNothing,
    );
  });

  testWidgets('liste toutes les réservations avec statut, lieu et total', (
    tester,
  ) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(),
    );
    expect(find.text('Historique des réservations'), findsOneWidget);
    for (final title in [
      'Villa avec jardin',
      'Studio meublé',
      'Appartement T2',
      'Studio lumineux',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
    expect(find.text('À payer'), findsOneWidget);
    expect(find.text('Confirmée'), findsOneWidget);
    expect(find.text('Terminée'), findsOneWidget);
    expect(find.text('Annulée'), findsOneWidget);
    expect(find.text('Limeil-Brévannes · Bois Fleuri'), findsOneWidget);
    expect(find.text('7 nuits · 2 voyageurs'), findsOneWidget);
    expect(find.text(_eur(138600)), findsOneWidget);
  });

  testWidgets('la recherche filtre par ville ; le filtre par statut aussi', (
    tester,
  ) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(),
    );
    await tester.enterText(find.byType(TextField), 'boissy');
    await settle(tester);
    expect(find.text('Appartement T2'), findsOneWidget);
    expect(find.text('Villa avec jardin'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await settle(tester);
    expect(find.text('Aucune réservation'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou vos filtres.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    await tapText(tester, 'Toutes');
    await tapText(tester, 'Annulées');
    expect(find.text('Studio lumineux'), findsOneWidget);
    expect(find.text('Studio meublé'), findsNothing);
  });

  testWidgets('détail d’une réservation confirmée : montants et politique', (
    tester,
  ) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(),
    );
    await tapText(tester, 'Studio meublé');
    expect(find.textContaining('Réf. SB-2026-'), findsOneWidget);
    expect(find.text('Frais de service'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Modérée · 100 % remboursé'), findsOneWidget);
    expect(find.text('Annuler la réservation'), findsOneWidget);
    expect(find.text('Finaliser le paiement'), findsNothing);
    expect(find.text('Remboursé'), findsNothing);
  });

  testWidgets('annuler une réservation confirmée : montant du serveur', (
    tester,
  ) async {
    final backend = HistoryBackend();
    await openHistory(tester, RouteName.accountBookingHistory, backend);
    await tapText(tester, 'Studio meublé');
    await tapText(tester, 'Annuler la réservation');
    expect(
      find.text(
        'Vous serez remboursé de ${_eur(27000)} selon la politique modérée.',
      ),
      findsOneWidget,
    );
    expect(
      backend.calls('POST', '/marketplace/bookings/$_confirmedId/cancel'),
      isEmpty,
    );
    await tapButton(tester, 'Annuler la réservation');
    expect(
      backend.calls('POST', '/marketplace/bookings/$_confirmedId/cancel'),
      hasLength(1),
    );
    expect(find.text('Réservation annulée'), findsOneWidget);
    expect(find.text('Annulée'), findsNWidgets(2));
  });

  testWidgets('« Conserver » ferme le dialogue sans rien envoyer', (
    tester,
  ) async {
    final backend = HistoryBackend();
    await openHistory(tester, RouteName.accountBookingHistory, backend);
    await tapText(tester, 'Studio meublé');
    await tapText(tester, 'Annuler la réservation');
    await tapText(tester, 'Conserver');
    expect(
      backend.calls('POST', '/marketplace/bookings/$_confirmedId/cancel'),
      isEmpty,
    );
    expect(find.text('Réservation annulée'), findsNothing);
  });

  testWidgets('refus du serveur : message d’erreur, réservation inchangée', (
    tester,
  ) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(cancelStatus: 422),
    );
    await tapText(tester, 'Studio meublé');
    await tapText(tester, 'Annuler la réservation');
    await tapButton(tester, 'Annuler la réservation');
    expect(
      find.text('Cette réservation ne peut plus être annulée.'),
      findsOneWidget,
    );
    expect(find.text('Confirmée'), findsOneWidget);
  });

  testWidgets('réservation à payer : aucun montant encaissé, finaliser', (
    tester,
  ) async {
    final app = await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(),
    );
    await tapText(tester, 'Villa avec jardin');
    expect(find.text('Stricte · 50 % remboursé'), findsOneWidget);
    await tapText(tester, 'Annuler la réservation');
    expect(
      find.text(
        'Aucun paiement n’a été encaissé : l’annulation libère simplement les dates.',
      ),
      findsOneWidget,
    );
    await tapText(tester, 'Conserver');
    await tapText(tester, 'Villa avec jardin');
    await tapText(tester, 'Finaliser le paiement');
    expect(app.router.current.name, RouteName.accountBookingsToPay);
    expect(find.text('Réservations à payer'), findsOneWidget);
  });

  testWidgets('réservation annulée : montant remboursé affiché', (
    tester,
  ) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(),
    );
    await tapText(tester, 'Studio lumineux');
    expect(find.text('Remboursé'), findsOneWidget);
    expect(find.text('Annuler la réservation'), findsNothing);
    expect(find.text('Finaliser le paiement'), findsNothing);
  });

  testWidgets('aucune réservation : état vide', (tester) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
      HistoryBackend(bookings: []),
    );
    expect(find.text('Aucune réservation'), findsOneWidget);
    expect(find.text('Vos réservations apparaîtront ici.'), findsOneWidget);
  });

  testWidgets('erreur serveur : message et « Réessayer »', (tester) async {
    await openHistory(
      tester,
      RouteName.accountBookingHistory,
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
        RouteName.accountBookingHistory,
        HistoryBackend(),
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Studio meublé');
      expect(tester.takeException(), isNull);
    });
  }
}
