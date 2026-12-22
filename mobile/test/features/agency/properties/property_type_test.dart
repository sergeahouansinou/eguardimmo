import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/properties/screens/property_wizard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'properties_harness.dart';

Future<void> _open(
  WidgetTester tester, {
  Size size = const Size(390, 1400),
  double textScale = 1,
}) => openProperties(
  tester,
  route: RouteName.agencyPropertyType,
  size: size,
  textScale: textScale,
);

void main() {
  group('60 · type de propriété', () {
    testWidgets('onze types, appartement présélectionné et son aide', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Nouvelle annonce'), findsOneWidget);
      expect(find.text('Sélectionnez le type de bien'), findsOneWidget);
      for (final label in [
        'Appartement',
        'Studio',
        'Maison',
        'Immeuble',
        'Résidence',
        'Bureau',
        'Local commercial',
        'Parking',
        'Garage',
        'Cave',
        'Terrain',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Lot dans un immeuble'), findsOneWidget);
      expect(find.text('Continuer : Appartement'), findsOneWidget);
      expect(
        find.textContaining('Un site de type immeuble est créé avec son'),
        findsOneWidget,
      );
    });

    testWidgets('choisir un type met à jour l’aide et le bouton', (
      tester,
    ) async {
      await _open(tester);
      await tester.tap(find.text('Terrain'));
      await tester.pumpAndSettle();
      expect(find.text('Continuer : Terrain'), findsOneWidget);
      expect(
        find.text('Un terrain n’a ni pièces, ni équipements, ni charges.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Maison'));
      await tester.pumpAndSettle();
      expect(find.text('Continuer : Maison'), findsOneWidget);
      expect(
        find.text(
          'Une maison ne porte qu’un seul lot : il est créé avec le site.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('« Continuer » ouvre l’assistant avec le type choisi', (
      tester,
    ) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyPropertyType,
      );
      await tester.tap(find.text('Garage'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer : Garage'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyPropertyWizard);
      expect(find.byType(PropertyWizardScreen), findsOneWidget);
      expect(find.text('Garage'), findsOneWidget);
      expect(find.text('Prix'), findsOneWidget);
    });

    testWidgets('le retour ramène à la liste des propriétés', (tester) async {
      final (app, _) = await openProperties(tester);
      await tester.tap(find.byTooltip('Nouvelle propriété'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyPropertyType);
      await tester.tap(find.byTooltip('Retour'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyPropertiesHome);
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
          await _open(tester, size: Size(width, 2400), textScale: scale);
        } finally {
          FlutterError.onError = previous;
        }
        expect(overflows, isEmpty);
        expect(find.text('Terrain'), findsOneWidget);
      });
    }
  });
}
