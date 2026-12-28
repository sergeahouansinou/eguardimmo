import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../properties/properties_api.dart';
import '../properties/properties_harness.dart';

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  PropertiesApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openProperties(
  tester,
  route: RouteName.agencyUnitsHome,
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  group('69 · inventaires et unités', () {
    testWidgets('liste des unités actives, statuts et compteur', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Inventaires & Unités'), findsOneWidget);
      expect(find.text('4 unités'), findsOneWidget);
      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('P-1'), findsOneWidget);
      expect(find.text('A-0'), findsNothing);
      expect(find.text('Loué', findRichText: true), findsOneWidget);
      expect(
        find.textContaining('Annexe de A-1', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Résidence Roy · Étage 1'), findsOneWidget);
      expect(find.text('Résidence Roy · Sous-sol'), findsOneWidget);
      expect(find.byTooltip('Nouvelle unité'), findsOneWidget);
    });

    testWidgets('recherche et catégorie réduisent la liste', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Toutes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Parkings').last);
      await tester.pumpAndSettle();
      expect(find.text('1 unité'), findsOneWidget);
      expect(find.text('P-1'), findsOneWidget);
      await tester.tap(find.text('Parkings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toutes').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'villa');
      await tester.pumpAndSettle();
      expect(find.text('1 unité'), findsOneWidget);
      expect(find.text('V-1'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucune unité trouvée'), findsOneWidget);
    });

    testWidgets('filtre Statut : archivées', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les unités'), findsOneWidget);
      await tester.tap(find.text('Archivées'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('1 unité'), findsOneWidget);
      expect(find.text('A-0'), findsOneWidget);
      expect(find.text('Archivée', findRichText: true), findsOneWidget);
    });

    testWidgets('menu : archiver un lot avec annexe active est refusé', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.bySemanticsLabel('Actions pour Appartement A-1'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Voir la propriété'), findsOneWidget);
      await tester.tap(find.text('Archiver'));
      await tester.pumpAndSettle();
      expect(
        find.text('Archivez d’abord les annexes actives de cette unité'),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('menu : archiver une unité envoie la requête', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.bySemanticsLabel('Actions pour Appartement A-2'));
      await tester.pumpAndSettle();
      expect(find.text('Créer un bail'), findsOneWidget);
      await tester.tap(find.text('Archiver'));
      await tester.pumpAndSettle();
      expect(find.text('Unité archivée'), findsOneWidget);
      final writes = writesOf(app);
      expect(writes.single.method, 'POST');
      expect(writes.single.path, endsWith('/archive'));
    });

    testWidgets('menu : Modifier ouvre le formulaire du lot', (tester) async {
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Actions pour Appartement A-2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Modifier'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier l’unité'), findsOneWidget);
    });

    testWidgets('menu : Voir la propriété ouvre la fiche du bien', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Actions pour Appartement A-2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Voir la propriété'));
      await tester.pumpAndSettle();
      expect(find.text('Inventaires & Unités'), findsNothing);
      expect(find.text('Résidence Roy'), findsWidgets);
    });

    testWidgets('menu : Créer un bail ouvre le formulaire de bail', (
      tester,
    ) async {
      final server = PropertiesApi();
      server.script['GET /catalog/vocabularies/lease_component/terms'] = [
        apiFixture('agency/leases/lease_components'),
      ];
      server.script['GET /catalog/custom-fields/lease'] = [
        apiFixture('agency/leases/custom_fields'),
      ];
      await _open(tester, server: server);
      await tester.tap(find.bySemanticsLabel('Actions pour Appartement A-2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer un bail'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau contrat'), findsOneWidget);
      expect(find.textContaining('Appartement A-2'), findsWidgets);
    });

    testWidgets('menu : une unité archivée se restaure', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archivées'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == 'Actions pour Appartement A-0',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restaurer'));
      await tester.pumpAndSettle();
      expect(find.text('Unité restaurée'), findsOneWidget);
      expect(writesOf(app).single.method, 'DELETE');
    });

    testWidgets('le bouton d’ajout ouvre le formulaire de lot', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Nouvelle unité'));
      await tester.pumpAndSettle();
      expect(find.text('Nouvelle unité'), findsOneWidget);
    });

    testWidgets('liste en panne : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /units'] = [networkFailure()];
      await _open(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('A-1'), findsOneWidget);
    });

    testWidgets('rôle comptable : aucune action d’écriture', (tester) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      final (app, _) = await _open(tester, server: server);
      expect(find.byTooltip('Nouvelle unité'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Actions pour Appartement A-2'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Archiver'), findsNothing);
      expect(find.text('Voir la propriété'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        await _open(tester, size: Size(width, 1800), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('A-1'), findsOneWidget);
      });
    }
  });
}
