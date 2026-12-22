import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

void main() {
  group('59 · propriétés', () {
    testWidgets('liste : nom, adresse, type, lots et statut', (tester) async {
      await openProperties(tester);
      expect(find.text('Propriétés'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('Villa des Pins'), findsOneWidget);
      expect(find.text('Ancien entrepôt'), findsOneWidget);
      expect(find.textContaining('12 rue des Lilas'), findsOneWidget);
      expect(find.text('Immeuble · 2 lots'), findsOneWidget);
      expect(find.text('Maison · 1 lot'), findsOneWidget);
      expect(find.text('Archivé', findRichText: true), findsOneWidget);
      expect(find.text('Actif', findRichText: true), findsNWidgets(2));
      expect(find.byTooltip('Nouvelle propriété'), findsOneWidget);
      expect(find.byTooltip('Filtrer les propriétés'), findsOneWidget);
    });

    testWidgets('liste vide : message d’aide', (tester) async {
      final server = PropertiesApi();
      server.script['GET /properties'] = [propertiesFixture('units_empty')];
      await openProperties(tester, server: server);
      expect(find.text('Aucune propriété trouvée'), findsOneWidget);
      expect(find.text('Modifiez votre recherche ou vos filtres.'), findsOne);
    });

    testWidgets('panne : message puis reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /properties'] = [networkFailure()];
      await openProperties(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    testWidgets('recherche par ville puis aucun résultat', (tester) async {
      await openProperties(tester);
      await tester.enterText(find.byType(TextField).first, 'cotonou');
      await tester.pumpAndSettle();
      expect(find.text('Ancien entrepôt'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsNothing);
      await tester.enterText(find.byType(TextField).first, 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucune propriété trouvée'), findsOneWidget);
    });

    testWidgets('sélecteur de statut : archivés puis actifs', (tester) async {
      await openProperties(tester);
      await tester.tap(find.text('Tous'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archivés').last);
      await tester.pumpAndSettle();
      expect(find.text('Ancien entrepôt'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsNothing);
      await tester.tap(find.text('Archivés').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Actifs').last);
      await tester.pumpAndSettle();
      expect(find.text('Ancien entrepôt'), findsNothing);
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    testWidgets('filtre par type de site, puis initialisation', (tester) async {
      await openProperties(tester);
      await tester.tap(find.byTooltip('Filtrer les propriétés'));
      await tester.pumpAndSettle();
      expect(find.text('Filtrer les propriétés'), findsWidgets);
      await tester.tap(find.text('Maison'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Appliquer'));
      await tester.pumpAndSettle();
      expect(find.text('Filtre actif : Maison'), findsOneWidget);
      expect(find.text('Villa des Pins'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsNothing);
      await tester.tap(find.text('Initialiser le filtre'));
      await tester.pumpAndSettle();
      expect(find.text('Filtre actif : Maison'), findsNothing);
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    testWidgets('« + » ouvre le choix du type de propriété', (tester) async {
      final (app, _) = await openProperties(tester);
      await tester.tap(find.byTooltip('Nouvelle propriété'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyPropertyType);
    });

    testWidgets('toucher une ligne ouvre la fiche du bien', (tester) async {
      final (app, _) = await openProperties(tester);
      await tapText(tester, 'Résidence Roy');
      expect(app.router.current.name, RouteName.agencyProperty);
    });

    testWidgets('menu d’une ligne : lots, galerie, annonce, modifier', (
      tester,
    ) async {
      final (app, _) = await openProperties(tester);
      await tester.tap(find.byTooltip('Actions pour Résidence Roy'));
      await tester.pumpAndSettle();
      for (final label in [
        'Ouvrir la fiche',
        'Lots du bien',
        'Galerie photos',
        'Annonce',
        'Modifier',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      await tester.tap(find.text('Lots du bien'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyPropertyUnits);
    });

    testWidgets('rôle comptable : lecture seule, ni création ni modification', (
      tester,
    ) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await openProperties(tester, server: server);
      expect(find.byTooltip('Nouvelle propriété'), findsNothing);
      expect(find.textContaining('Lecture seule'), findsOneWidget);
      await tester.tap(find.byTooltip('Actions pour Résidence Roy'));
      await tester.pumpAndSettle();
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Ouvrir la fiche'), findsOneWidget);
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        final previous = FlutterError.onError;
        final overflows = <String>[];
        FlutterError.onError = (details) {
          final text = details.toString();
          if (text.contains('overflowed')) {
            overflows.add(text);
          } else {
            previous?.call(details);
          }
        };
        try {
          await openProperties(
            tester,
            size: Size(width, 1800),
            textScale: scale,
          );
        } finally {
          FlutterError.onError = previous;
        }
        expect(overflows, isEmpty);
        expect(find.text('Résidence Roy'), findsOneWidget);
      });
    }
  });
}
