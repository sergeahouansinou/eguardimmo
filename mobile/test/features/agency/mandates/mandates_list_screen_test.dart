import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/mandates/widgets/mandate_list_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

Future<void> chooseFilter(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la liste affiche chiffres, recherche et mandats du registre', (
    tester,
  ) async {
    await openMandates(tester);
    expect(find.text('Mandats'), findsOneWidget);
    expect(find.text('Mandats actifs'), findsOneWidget);
    expect(find.text('Demandes de fin'), findsOneWidget);
    expect(find.text('Échéances à 90 j'), findsOneWidget);
    expect(find.text('Propriétaire, référence, logement…'), findsOneWidget);
    expect(find.text('SCI Delmas'), findsOneWidget);
    expect(find.text('Édouard Gillet'), findsOneWidget);
    expect(find.text('MD-2026-0001'), findsOneWidget);
    expect(find.text('Résidence Roy · 1 logement'), findsNWidgets(2));
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('Brouillon'), findsOneWidget);
    expect(find.text('7,00 % HT'), findsOneWidget);
    expect(find.text('Demande de fin du propriétaire'), findsOneWidget);
    expect(find.text('À signer pour être activé'), findsOneWidget);
    expect(find.text('MD-2025-0007'), findsNothing);
  });

  testWidgets('les chiffres comptent actifs et demandes de fin', (
    tester,
  ) async {
    await openMandates(tester);
    final stats = find.byType(MandateStats);
    expect(
      find.descendant(of: stats, matching: find.text('1')),
      findsNWidgets(2),
    );
    expect(
      find.descendant(of: stats, matching: find.text('0')),
      findsOneWidget,
    );
  });

  testWidgets('le filtre Archivés affiche les mandats archivés seuls', (
    tester,
  ) async {
    await openMandates(tester);
    await chooseFilter(tester, 'Archivés');
    expect(find.text('MD-2025-0007'), findsOneWidget);
    expect(find.text('Archivé'), findsOneWidget);
    expect(find.text('Édouard Gillet'), findsNothing);
  });

  testWidgets('le filtre Brouillons ne garde que les brouillons', (
    tester,
  ) async {
    await openMandates(tester);
    await chooseFilter(tester, 'Brouillons');
    expect(find.text('Édouard Gillet'), findsOneWidget);
    expect(find.text('SCI Delmas'), findsNothing);
  });

  testWidgets('la recherche filtre par propriétaire et par référence', (
    tester,
  ) async {
    await openMandates(tester);
    await tester.enterText(find.byType(TextField), 'gillet');
    await tester.pumpAndSettle();
    expect(find.text('Édouard Gillet'), findsOneWidget);
    expect(find.text('SCI Delmas'), findsNothing);
    await tester.enterText(find.byType(TextField), 'MD-2026-0001');
    await tester.pumpAndSettle();
    expect(find.text('SCI Delmas'), findsOneWidget);
    expect(find.text('Édouard Gillet'), findsNothing);
  });

  testWidgets('une recherche sans résultat l’annonce', (tester) async {
    await openMandates(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun mandat trouvé'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou le statut sélectionné.'),
      findsOneWidget,
    );
  });

  testWidgets('une liste vide invite à créer le premier mandat', (
    tester,
  ) async {
    final server = MandatesApi()
      ..activeList = mandatesFixture('list_empty')
      ..archivedList = mandatesFixture('list_empty');
    await openMandates(tester, server: server);
    expect(find.text('Aucun mandat pour le moment'), findsOneWidget);
    expect(
      find.text('Touchez + pour créer le premier mandat de gestion.'),
      findsOneWidget,
    );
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

  testWidgets('les raccourcis ouvrent propriétaires et honoraires', (
    tester,
  ) async {
    final (app, _) = await openMandates(tester);
    await tester.tap(find.text('Propriétaires'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyMandants);
    app.router.navigator!.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Honoraires par défaut'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyMandateTerms);
  });

  testWidgets('le bouton de création n’existe que pour qui peut écrire', (
    tester,
  ) async {
    await openMandates(tester);
    expect(find.byTooltip('Nouveau mandat'), findsOneWidget);
  });

  testWidgets('le bouton + ouvre la feuille Nouveau mandat de gestion', (
    tester,
  ) async {
    await openMandates(tester);
    await tester.tap(find.byTooltip('Nouveau mandat'));
    await tester.pumpAndSettle();
    expect(find.text('Nouveau mandat de gestion'), findsOneWidget);
    expect(find.text('Créer le mandat'), findsOneWidget);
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
    await openMandates(tester, size: const Size(320, 2400), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('SCI Delmas'), findsOneWidget);
  });
}
