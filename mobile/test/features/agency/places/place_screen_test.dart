import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../properties/properties_api.dart';
import '../properties/properties_harness.dart';

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  PropertiesApi? server,
  String id = propertyRoy,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openProperties(
  tester,
  route: RouteName.agencyPlace,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  group('72 · localisation', () {
    testWidgets('affiche la carte, l’adresse et les liens', (tester) async {
      await _open(tester);
      expect(find.text('Localisation'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsWidgets);
      expect(find.text('France (FR)'), findsOneWidget);
      expect(find.text('12 rue des Lilas'), findsOneWidget);
      expect(find.text('69003'), findsOneWidget);
      expect(find.text('Lyon'), findsOneWidget);
      expect(find.text('Complément'), findsNothing);
      expect(find.text('Unités rattachées'), findsOneWidget);
      expect(find.text('2 actives'), findsOneWidget);
      expect(find.text('Voir la propriété'), findsOneWidget);
      expect(find.text('Ouvrir dans Plans'), findsOneWidget);
      expect(find.text('Modifier l’emplacement'), findsOneWidget);
    });

    testWidgets('le complément s’affiche quand il existe', (tester) async {
      await _open(tester, id: propertyArchived);
      expect(find.text('Ancien entrepôt'), findsWidgets);
      expect(find.text('Entrepôt B'), findsOneWidget);
      expect(find.text('Code postal'), findsNothing);
      expect(find.text('Bénin (BJ)'), findsOneWidget);
    });

    testWidgets('bascule Plan / Hybride', (tester) async {
      await _open(tester);
      expect(find.bySemanticsLabel('Plan'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Hybride'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Hybride'), findsOneWidget);
    });

    testWidgets('Ouvrir dans Plans lance l’adresse', (tester) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.text('Ouvrir dans Plans'));
      await tester.pumpAndSettle();
      expect(find.text('Ouverture de l’adresse dans Plans'), findsOneWidget);
      final uri = app.opener.opened.single;
      expect(uri.queryParameters['query'], contains('12 rue des Lilas'));
    });

    testWidgets('Voir la propriété ouvre la fiche du bien', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Voir la propriété'));
      await tester.pumpAndSettle();
      expect(find.text('Localisation'), findsNothing);
      expect(find.text('Résidence Roy'), findsWidgets);
    });

    testWidgets('Modifier l’emplacement ouvre le formulaire prérempli', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Modifier l’emplacement'));
      await tester.pumpAndSettle();
      expect(find.text('Emplacement'), findsOneWidget);
      expect(find.text('Enregistrer les modifications'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    testWidgets('fiche en panne : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /properties/$propertyRoy'] = [networkFailure()];
      await _open(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('12 rue des Lilas'), findsOneWidget);
    });

    testWidgets('rôle comptable : aucune action de modification', (
      tester,
    ) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await _open(tester, server: server);
      expect(find.text('12 rue des Lilas'), findsOneWidget);
      expect(find.text('Modifier l’emplacement'), findsNothing);
      expect(find.byTooltip('Modifier l’emplacement'), findsNothing);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        await _open(tester, size: Size(width, 2400), textScale: scale);
        expect(tester.takeException(), isNull);
        expect(find.text('12 rue des Lilas'), findsOneWidget);
      });
    }
  });
}
