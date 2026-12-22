import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'support/leads_api.dart';
import 'support/leads_harness.dart';

Future<void> chooseFilter(WidgetTester tester, String label) async {
  await tester.tap(find.byTooltip('Filtrer par statut'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('la liste affiche titre, recherche et leads du registre', (
    tester,
  ) async {
    await openLeads(tester);
    expect(find.text('Leads'), findsOneWidget);
    expect(find.text('Rechercher un prospect ou un bien…'), findsOneWidget);
    expect(find.text('Marie K.'), findsOneWidget);
    expect(find.text('Jean Dupont'), findsOneWidget);
    expect(find.text('Aïcha Bamba'), findsOneWidget);
    expect(find.text('Nouveau'), findsNWidgets(2));
    expect(find.text('Répondu'), findsOneWidget);
    expect(find.text('jean.dupont@example.com'), findsOneWidget);
    expect(find.text('Application'), findsOneWidget);
    expect(find.text('Visite souhaitée : Samedi matin'), findsOneWidget);
    expect(find.text('Studio lumineux · Cotonou'), findsNWidgets(2));
    expect(find.text('Annonce sans titre'), findsNothing);
    expect(find.text('Reçu hier'), findsOneWidget);
    expect(find.text('Reçu il y a 2 j'), findsOneWidget);
    expect(find.text('Reçu il y a 5 j'), findsOneWidget);
  });

  testWidgets('le sélecteur annonce les effectifs par statut', (tester) async {
    await openLeads(tester);
    await tester.tap(find.byTooltip('Filtrer par statut'));
    await tester.pumpAndSettle();
    expect(find.text('Tous'), findsWidgets);
    expect(find.text('Nouveaux'), findsOneWidget);
    expect(find.text('Répondus'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('le filtre Répondus ne garde que les leads répondus', (
    tester,
  ) async {
    await openLeads(tester);
    await chooseFilter(tester, 'Répondus');
    expect(find.text('Jean Dupont'), findsOneWidget);
    expect(find.text('Marie K.'), findsNothing);
    await chooseFilter(tester, 'Nouveaux');
    expect(find.text('Marie K.'), findsOneWidget);
    expect(find.text('Jean Dupont'), findsNothing);
  });

  testWidgets('la recherche filtre par prospect et par bien', (tester) async {
    await openLeads(tester);
    await tester.enterText(find.byType(TextField), 'dupont');
    await tester.pumpAndSettle();
    expect(find.text('Jean Dupont'), findsOneWidget);
    expect(find.text('Marie K.'), findsNothing);
    await tester.enterText(find.byType(TextField), 'AICHA');
    await tester.pumpAndSettle();
    expect(find.text('Aïcha Bamba'), findsOneWidget);
    expect(find.text('Jean Dupont'), findsNothing);
  });

  testWidgets('une recherche sans résultat l’annonce', (tester) async {
    await openLeads(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun lead trouvé'), findsOneWidget);
    expect(
      find.text(
        'Les demandes de visite reçues sur vos annonces apparaissent ici.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('une liste vide affiche l’état vide', (tester) async {
    await openLeads(
      tester,
      server: LeadsApi()..list = leadsFixture('list_empty'),
    );
    expect(find.text('Aucun lead trouvé'), findsOneWidget);
  });

  testWidgets('une liste en panne propose de réessayer', (tester) async {
    final server = LeadsApi();
    server.script['GET /listings/leads'] = [networkFailure()];
    await openLeads(tester, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Marie K.'), findsNothing);
    await tapText(tester, 'Réessayer');
    expect(find.text('Marie K.'), findsOneWidget);
  });

  testWidgets('un refus du serveur est affiché avec son message', (
    tester,
  ) async {
    final server = LeadsApi();
    server.script['GET /listings/leads'] = [
      leadsProblem('problem_role_forbidden', 403),
    ];
    await openLeads(tester, server: server);
    expect(find.text('Votre rôle ne permet pas cette action.'), findsOneWidget);
  });

  testWidgets('toucher un lead ouvre sa fiche', (tester) async {
    final (app, api) = await openLeads(tester);
    await tapText(tester, 'Marie K.');
    expect(app.router.current.name, RouteName.agencyLead);
    expect(find.text('Détail du lead'), findsOneWidget);
    expect(
      api.reads.any((c) => c.path.endsWith('/listings/leads/$appLeadId')),
      isTrue,
    );
  });

  testWidgets('le bouton + ouvre la saisie d’un lead', (tester) async {
    final (app, _) = await openLeads(tester);
    await tester.tap(find.byTooltip('Nouveau lead'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyLeadNew);
    expect(find.text('Nouveau lead'), findsWidgets);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await openLeads(tester, size: const Size(320, 1800), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Marie K.'), findsOneWidget);
  });
}
