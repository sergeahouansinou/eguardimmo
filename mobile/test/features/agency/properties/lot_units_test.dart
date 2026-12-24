import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/properties/screens/unit_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'lot_overflow.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  String property = propertyRoy,
  PropertiesApi? server,
}) => openProperties(
  tester,
  route: RouteName.agencyPropertyUnits,
  arguments: ResourceArgs(property),
  server: server,
);

Future<void> _pick(WidgetTester tester, String scope) async {
  await tester.tap(
    find.byIcon(const IconData(0xf5d5, fontFamily: 'AuthIcons')),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(scope).last);
  await tester.pumpAndSettle();
}

void main() {
  group('65 · unités du bien', () {
    testWidgets('liste : statut, locataire, annexes, compteurs et photos', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Unités'), findsOneWidget);
      expect(find.text('3 unités'), findsOneWidget);
      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('Occupé'), findsOneWidget);
      expect(find.text('Disponible'), findsNWidgets(2));
      expect(find.text('Awa Diallo'), findsOneWidget);
      expect(find.text('Annexes : P-1 Parking'), findsOneWidget);
      expect(find.text('Photos (2)'), findsOneWidget);
      expect(find.text('A-0'), findsNothing);
      expect(find.byTooltip('Nouvelle unité'), findsOneWidget);
    });

    testWidgets('filtres : occupés, disponibles et archivés', (tester) async {
      await _open(tester);
      await _pick(tester, 'Occupés');
      expect(find.text('A-1'), findsOneWidget);
      expect(find.text('A-2'), findsNothing);
      await _pick(tester, 'Disponibles');
      expect(find.text('A-1'), findsNothing);
      expect(find.text('A-2'), findsOneWidget);
      expect(find.text('P-1'), findsOneWidget);
      await _pick(tester, 'Archivés');
      expect(find.text('A-0'), findsOneWidget);
      expect(find.text('Archivé'), findsOneWidget);
    });

    testWidgets('recherche par référence et état vide', (tester) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField), 'A-2');
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Modifier A-1'), findsNothing);
      expect(find.bySemanticsLabel('Modifier A-2'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucune unité pour cette propriété'), findsOneWidget);
      expect(
        find.text('Modifiez votre recherche ou le filtre.'),
        findsOneWidget,
      );
    });

    testWidgets('bien sans lot : état vide', (tester) async {
      await _open(tester, property: propertyVilla);
      expect(find.text('Aucune unité pour cette propriété'), findsOneWidget);
      expect(find.text('0 unité'), findsOneWidget);
    });

    testWidgets('archivage d’un lot libre : confirmation puis requête', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.bySemanticsLabel('Actions pour A-2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archiver le lot'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Il disparaît des listes'), findsOneWidget);
      await tester.tap(find.text('Non'));
      await tester.pumpAndSettle();
      expect(writesOf(app), isEmpty);
      await tester.tap(find.bySemanticsLabel('Actions pour A-2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archiver le lot'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, archiver'));
      await tester.pumpAndSettle();
      final call = writesOf(app).single;
      expect(call.method, 'POST');
      expect(call.path, endsWith('/units/$unitA2/archive'));
      expect(find.text('Lot archivé avec succès'), findsOneWidget);
    });

    testWidgets('lot occupé : archivage verrouillé avec message', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.bySemanticsLabel('Actions pour A-1'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Impossible : un bail actif y est rattaché'),
        findsOneWidget,
      );
      await tester.tap(find.textContaining('Archiver le lot').first);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('A-1 est occupé : un bail actif y est rattaché'),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('lot archivé : restauration', (tester) async {
      final (app, _) = await _open(tester);
      await _pick(tester, 'Archivés');
      await tester.tap(find.bySemanticsLabel('Actions pour A-0'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restaurer le lot'));
      await tester.pumpAndSettle();
      final call = writesOf(app).single;
      expect(call.method, 'DELETE');
      expect(call.path, endsWith('/units/$unitA0/archive'));
      expect(find.text('Lot restauré avec succès'), findsOneWidget);
    });

    testWidgets('navigation : photos, modification et nouvelle unité', (
      tester,
    ) async {
      final (app, _) = await _open(tester);
      await tester.tap(find.text('Photos (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Photos · A-1'), findsOneWidget);
      app.router.navigator!.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Modifier A-2'));
      await tester.pumpAndSettle();
      expect(find.byType(UnitFormScreen), findsOneWidget);
      app.router.navigator!.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Nouvelle unité'));
      await tester.pumpAndSettle();
      expect(find.byType(UnitFormScreen), findsOneWidget);
    });

    testWidgets('rôle comptable : lecture seule', (tester) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await _open(tester, server: server);
      expect(find.byTooltip('Nouvelle unité'), findsNothing);
      await tester.tap(find.bySemanticsLabel('Actions pour A-2'));
      await tester.pumpAndSettle();
      expect(find.text('Gérer les photos'), findsOneWidget);
      expect(find.text('Archiver le lot'), findsNothing);
      expect(find.text('Modifier l’unité'), findsNothing);
    });

    testWidgets('panne réseau : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /units'] = [
        propertiesFixture('units'),
        networkFailure(),
      ];
      await _open(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('3 unités'), findsOneWidget);
    });

    testWidgets('320 et 375 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        route: RouteName.agencyPropertyUnits,
        arguments: const ResourceArgs(propertyRoy),
      );
    });
  });
}
