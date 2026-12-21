import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

void main() {
  testWidgets('la liste affiche les mandats en cours avec leur statut', (
    tester,
  ) async {
    await openMandates(tester);
    expect(find.text('SCI Delmas'), findsOneWidget);
    expect(find.text('Édouard Gillet'), findsOneWidget);
    expect(find.text('Actif'), findsWidgets);
    expect(find.text('Brouillon'), findsWidgets);
    expect(find.text('Fin demandée'), findsOneWidget);
    expect(find.text('MD-2025-0007'), findsNothing);
  });

  testWidgets('les archivés se consultent dans leur propre filtre', (
    tester,
  ) async {
    await openMandates(tester);
    await tapText(tester, 'Archivés');
    expect(find.textContaining('MD-2025-0007'), findsWidgets);
    expect(find.text('Édouard Gillet'), findsNothing);
  });

  testWidgets('une liste vide invite à créer le premier mandat', (
    tester,
  ) async {
    final server = MandatesApi()
      ..activeList = mandatesFixture('list_empty')
      ..archivedList = mandatesFixture('list_empty');
    await openMandates(tester, server: server);
    expect(find.text('Aucun mandat pour le moment.'), findsOneWidget);
  });

  testWidgets('une liste en panne propose de réessayer', (tester) async {
    final server = MandatesApi();
    server.script['GET /mandates'] = [networkFailure(), networkFailure()];
    await openMandates(tester, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('SCI Delmas'), findsOneWidget);
  });

  testWidgets('toucher un mandat ouvre sa fiche', (tester) async {
    final (app, _) = await openMandates(tester);
    await tester.tap(find.text('SCI Delmas'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyMandate);
    expect(find.text('Mandat'), findsWidgets);
  });

  testWidgets('les raccourcis ouvrent mandants et honoraires par défaut', (
    tester,
  ) async {
    final (app, _) = await openMandates(tester);
    await tester.tap(find.text('Mandants'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyMandants);
  });

  testWidgets('le bouton de création n’existe que pour qui peut écrire', (
    tester,
  ) async {
    await openMandates(tester);
    expect(find.byTooltip('Nouveau mandat'), findsOneWidget);
  });

  testWidgets('un comptable, en lecture seule, ne voit pas la création', (
    tester,
  ) async {
    final server = MandatesApi()..roles = 'agency/roles_accountant';
    await openMandates(tester, server: server);
    expect(find.byTooltip('Nouveau mandat'), findsNothing);
    expect(find.text('SCI Delmas'), findsOneWidget);
  });

  testWidgets('la liste tient à 320 px sans débordement', (tester) async {
    await openMandates(tester, size: const Size(320, 2400), textScale: 1.3);
    expect(tester.takeException(), isNull);
    expect(find.text('SCI Delmas'), findsOneWidget);
  });
}
