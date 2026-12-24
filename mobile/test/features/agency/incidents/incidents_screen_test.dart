import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'incidents_harness.dart';

void main() {
  testWidgets('liste : titre, filtre, recherche, badges et lignes', (
    tester,
  ) async {
    await openIncidents(tester, listRoute);
    for (final text in [
      'Maintenance & Incidents',
      "Fuite sous l'évier de la cuisine",
      'Peinture écaillée',
      'Serrure bloquée',
      'Rayure parquet',
      'Doublon',
      'Cuisine - Évier · T3, Marseille',
      'Élevé',
      'Faible',
      'Moyen',
      'En attente',
      'En cours',
      'Résolu',
      'Ignoré',
      'Annulé',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.text('Rechercher un incident…'), findsOneWidget);
    expect(find.byTooltip('Signaler un incident'), findsOneWidget);
    expect(find.text('il y a 2 semaines'), findsWidgets);
  });

  testWidgets('seul l’incident résolu porte la mention « Résolu »', (
    tester,
  ) async {
    await openIncidents(tester, listRoute);
    expect(find.text('Résolu'), findsNWidgets(2));
  });

  testWidgets('filtre de statut : ne garde que les incidents du statut', (
    tester,
  ) async {
    await openIncidents(tester, listRoute);
    await tester.tap(find.text('Tous'));
    await tester.pumpAndSettle();
    expect(find.text('Résolus'), findsOneWidget);
    await tester.tap(find.text('En cours').last);
    await tester.pumpAndSettle();
    expect(find.text('Peinture écaillée'), findsOneWidget);
    expect(find.text('Serrure bloquée'), findsNothing);
    expect(find.text('Doublon'), findsNothing);
  });

  testWidgets('recherche : filtre sur la description et le lieu', (
    tester,
  ) async {
    await openIncidents(tester, listRoute);
    await tester.enterText(find.byType(EditableText), 'cave');
    await tester.pumpAndSettle();
    expect(find.text('Serrure bloquée'), findsOneWidget);
    expect(find.text('Peinture écaillée'), findsNothing);
  });

  testWidgets('aucun résultat : message centré sans cadre', (tester) async {
    await openIncidents(tester, listRoute);
    await tester.enterText(find.byType(EditableText), 'zzzzqqq');
    await tester.pumpAndSettle();
    expect(find.text('Aucun incident trouvé'), findsOneWidget);
    expect(
      find.text('Changez de filtre ou signalez un nouvel incident.'),
      findsOneWidget,
    );
  });

  testWidgets('liste vide du serveur : même message', (tester) async {
    final server = IncidentsApi()
      ..script['GET /incidents'] = [apiFixture('agency/incidents/list_empty')];
    await openIncidents(tester, listRoute, server: server);
    expect(find.text('Aucun incident trouvé'), findsOneWidget);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = IncidentsApi()
      ..script['GET /incidents'] = [networkFailure()];
    await openIncidents(tester, listRoute, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Peinture écaillée'), findsOneWidget);
  });

  testWidgets('toucher une ligne ouvre la fiche', (tester) async {
    final (app, _) = await openIncidents(tester, listRoute);
    await tester.tap(find.text('Peinture écaillée'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, detailRoute);
    expect(app.router.current.arguments, isA<ResourceArgs>());
  });

  testWidgets('« + » ouvre le signalement', (tester) async {
    final (app, _) = await openIncidents(tester, listRoute);
    await tester.tap(find.byTooltip('Signaler un incident'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, formRoute);
  });

  testWidgets('comptable : lecture seule, pas de bouton d’ajout', (
    tester,
  ) async {
    final server = IncidentsApi()..roles = 'agency/roles_accountant';
    await openIncidents(tester, listRoute, server: server);
    expect(find.text('Peinture écaillée'), findsOneWidget);
    expect(find.byTooltip('Signaler un incident'), findsNothing);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (320.0, 2.0)]) {
    testWidgets('${width.toInt()} px, texte ×$scale : aucun débordement', (
      tester,
    ) async {
      await openIncidents(
        tester,
        listRoute,
        size: Size(width, 3200),
        textScale: scale,
      );
      expect(find.text('Maintenance & Incidents'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
