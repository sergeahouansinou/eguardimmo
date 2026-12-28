import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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
  route: RouteName.agencyPlacesHome,
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  group('71 · emplacements', () {
    testWidgets('liste des emplacements actifs avec adresse et statuts', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Emplacements'), findsOneWidget);
      expect(find.text('2 emplacements'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('Villa des Pins'), findsOneWidget);
      expect(find.text('Ancien entrepôt'), findsNothing);
      expect(find.text('12 rue des Lilas, 69003 Lyon'), findsOneWidget);
      expect(find.textContaining('Immeuble', findRichText: true), findsWidgets);
      expect(
        find.textContaining('2 unités', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('1 unité', findRichText: true),
        findsOneWidget,
      );
      expect(find.byTooltip('Nouvel emplacement'), findsOneWidget);
    });

    testWidgets('sélecteur de type et recherche réduisent la liste', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Tous'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Maisons').last);
      await tester.pumpAndSettle();
      expect(find.text('1 emplacement'), findsOneWidget);
      expect(find.text('Villa des Pins'), findsOneWidget);
      await tester.tap(find.text('Maisons'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tous').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '69003');
      await tester.pumpAndSettle();
      expect(find.text('1 emplacement'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucun emplacement trouvé'), findsOneWidget);
    });

    testWidgets('filtre Statut : archivés', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les emplacements'), findsOneWidget);
      await tester.tap(find.text('Archivés'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('1 emplacement'), findsOneWidget);
      expect(find.text('Ancien entrepôt'), findsOneWidget);
      expect(
        find.textContaining('Archivé', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('filtre Ville', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Filtres'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Toutes'));
      await tester.pumpAndSettle();
      expect(find.text('Lyon'), findsOneWidget);
      await tester.tap(find.text('Lyon'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('1 emplacement'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    testWidgets('bouton carte ouvre l’adresse dans Plans', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(
        find.bySemanticsLabel('Voir Résidence Roy sur la carte'),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Ouverture de Résidence Roy dans Plans'),
        findsOneWidget,
      );
      final uri = app.opener.opened.single;
      expect(uri.scheme, 'https');
      expect(uri.queryParameters['query'], contains('12 rue des Lilas'));
      expect(uri.queryParameters['query'], contains('France'));
    });

    testWidgets('toucher une ligne ouvre la localisation', (tester) async {
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Voir Résidence Roy'));
      await tester.pumpAndSettle();
      expect(find.text('Localisation'), findsOneWidget);
      expect(find.text('12 rue des Lilas'), findsOneWidget);
    });

    testWidgets('le bouton d’ajout ouvre le formulaire de création', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Nouvel emplacement'));
      await tester.pumpAndSettle();
      expect(find.text('Localisation'), findsOneWidget);
      expect(find.text('Sauvegarder'), findsOneWidget);
      expect(find.text('France (FR)'), findsOneWidget);
    });

    testWidgets('liste en panne : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /properties'] = [networkFailure()];
      await _open(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    testWidgets('rôle comptable : pas de création', (tester) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await _open(tester, server: server);
      expect(find.byTooltip('Nouvel emplacement'), findsNothing);
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        await _open(tester, size: Size(width, 1800), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('Résidence Roy'), findsOneWidget);
      });
    }
  });
}
