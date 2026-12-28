import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'history_backend.dart';
import 'security_backend.dart' show settle;

void main() {
  testWidgets('la recherche reste fixe, hors du défilement', (tester) async {
    await openHistory(tester, RouteName.accountVisitHistory, HistoryBackend());
    expect(find.byType(PlancheSearchField), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(PlancheSearchField),
        matching: find.byType(Scrollable),
      ),
      findsNothing,
    );
  });

  testWidgets('liste les demandes avec statut, prix, créneau et message', (
    tester,
  ) async {
    await openHistory(tester, RouteName.accountVisitHistory, HistoryBackend());
    expect(find.text('Historique des visites'), findsOneWidget);
    expect(find.text('T3 lumineux, résidence Les Palmiers'), findsOneWidget);
    expect(find.text('Villa avec jardin et garage'), findsOneWidget);
    expect(find.text('Local commercial en rez-de-chaussée'), findsOneWidget);
    expect(find.text('Répondue'), findsNWidgets(2));
    expect(find.text('En attente'), findsOneWidget);
    expect(find.text('Boissy-Saint-Léger · Bois Fleuri'), findsOneWidget);
    expect(
      find.textContaining(
        '${Formatters.moneyCompact(82000, currency: 'EUR')} /mois',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.text('Demandée le 20 nov. 2026'), findsOneWidget);
    expect(find.text('Samedi 28 nov., 10 h – 12 h'), findsOneWidget);
    expect(find.text('Bonjour, je suis disponible le matin.'), findsOneWidget);
    expect(find.text('Voir l’annonce'), findsNWidgets(3));
    expect(find.text('Écrire à l’agence'), findsNWidgets(3));
  });

  testWidgets('recherche par agence et filtre « En attente »', (tester) async {
    await openHistory(tester, RouteName.accountVisitHistory, HistoryBackend());
    await tester.enterText(find.byType(TextField), 'mandat');
    await settle(tester);
    expect(find.text('Villa avec jardin et garage'), findsOneWidget);
    expect(find.text('T3 lumineux, résidence Les Palmiers'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await settle(tester);
    await tapText(tester, 'Toutes');
    await tapText(tester, 'Répondues');
    expect(find.text('Villa avec jardin et garage'), findsNothing);
    expect(find.text('Répondue'), findsNWidgets(2));
  });

  testWidgets('« Voir l’annonce » ouvre la fiche, absente si retirée', (
    tester,
  ) async {
    final app = await openHistory(
      tester,
      RouteName.accountVisitHistory,
      HistoryBackend(),
    );
    final buttons = tester
        .widgetList<PlancheGhostButton>(
          find.widgetWithText(PlancheGhostButton, 'Voir l’annonce'),
        )
        .toList();
    expect(buttons[0].onPressed, isNotNull);
    expect(buttons[1].onPressed, isNotNull);
    expect(buttons[2].onPressed, isNull);
    await tapText(tester, 'Voir l’annonce');
    expect(app.router.current.name, RouteName.listing);
    expect(app.router.current.arguments, const ListingArgs('k3m7q9x2v8nb'));
  });

  testWidgets('« Écrire à l’agence » ouvre la messagerie', (tester) async {
    final app = await openHistory(
      tester,
      RouteName.accountVisitHistory,
      HistoryBackend(),
    );
    await tapText(tester, 'Écrire à l’agence');
    expect(app.router.current.name, RouteName.messages);
  });

  testWidgets('aucune visite : état vide', (tester) async {
    await openHistory(
      tester,
      RouteName.accountVisitHistory,
      HistoryBackend(visits: 'account/empty_page'),
    );
    expect(find.text('Aucune visite'), findsOneWidget);
    expect(
      find.text('Demandez une visite depuis le détail d’une annonce.'),
      findsOneWidget,
    );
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
        RouteName.accountVisitHistory,
        HistoryBackend(),
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
