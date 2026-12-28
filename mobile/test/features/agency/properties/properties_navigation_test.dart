import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/properties/screens/property_form_screen.dart';
import 'package:eguardimmo/features/agency/properties/screens/property_wizard_screen.dart';
import 'package:eguardimmo/features/agency/properties/screens/unit_form_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'properties_api.dart';
import 'properties_harness.dart';

void main() {
  group('navigation vers les formulaires', () {
    testWidgets('fiche bien : « Modifier » ouvre le formulaire', (
      tester,
    ) async {
      await openProperties(
        tester,
        route: RouteName.agencyProperty,
        arguments: const ResourceArgs(propertyRoy),
      );
      await tapText(tester, 'Modifier');
      expect(find.byType(PropertyFormScreen), findsOneWidget);
    });

    testWidgets('accueil : « + » ouvre le choix du type puis l’assistant', (
      tester,
    ) async {
      await openProperties(tester);
      await tester.tap(find.byTooltip('Nouvelle propriété'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer : Appartement'));
      await tester.pumpAndSettle();
      expect(find.byType(PropertyWizardScreen), findsOneWidget);
      expect(find.byType(PropertyFormScreen), findsNothing);
    });

    testWidgets('fiche lot : « Modifier » ouvre le formulaire', (tester) async {
      await openProperties(
        tester,
        route: RouteName.agencyUnit,
        arguments: const ResourceArgs(unitA1),
      );
      await tester.tap(find.byTooltip('Modifier'));
      await tester.pumpAndSettle();
      expect(find.byType(UnitFormScreen), findsOneWidget);
    });
  });
}
