import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/properties/models/drafts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

void main() {
  group('formulaire bien', () {
    testWidgets('champs obligatoires contrôlés avant l’envoi', (tester) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyPropertyForm,
        arguments: const PropertyFormArgs(),
      );
      await tapText(tester, 'Enregistrer');
      expect(find.text('Le nom est obligatoire.'), findsOneWidget);
      expect(find.text('La ville est obligatoire.'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('422 : erreurs affichées sous les champs concernés', (
      tester,
    ) async {
      final server = PropertiesApi();
      server.script['POST /properties'] = [
        apiProblem('agency/properties/problem_validation_address', status: 422),
      ];
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyPropertyForm,
        arguments: const PropertyFormArgs(),
        server: server,
      );
      await tester.enterText(fieldAt(0), 'Résidence Roy');
      await tester.enterText(fieldAt(1), '12 rue des Lilas');
      await tester.enterText(fieldAt(4), 'Lyon');
      await tester.enterText(fieldAt(6), '5');
      await tapText(tester, 'Enregistrer');
      expect(find.text('La ville est invalide.'), findsOneWidget);
      expect(find.text('Valeur refusée.'), findsOneWidget);
      final body = bodyOf(writesOf(app).single);
      expect(body['name'], 'Résidence Roy');
      expect((body['address']! as Map)['country'], 'BJ');
      expect((body['custom_fields']! as Map)['floors_count'], 5);
    });

    testWidgets('modification : champs préremplis, version envoyée', (
      tester,
    ) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyPropertyForm,
        arguments: const PropertyFormArgs(propertyId: propertyRoy),
      );
      expect(find.text('Modifier le bien'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
      await tapText(tester, 'Enregistrer');
      final patch = writesOf(app).single;
      expect(patch.method, 'PATCH');
      expect(bodyOf(patch)['lock_version'], 3);
    });

    testWidgets('409 de version : proposition de recharger', (tester) async {
      final server = PropertiesApi();
      server.script['PATCH /properties/$propertyRoy'] = [
        apiProblem(
          'agency/properties/problem_property_version_conflict',
          status: 409,
        ),
      ];
      await openProperties(
        tester,
        route: RouteName.agencyPropertyForm,
        arguments: const PropertyFormArgs(propertyId: propertyRoy),
        server: server,
      );
      await tapText(tester, 'Enregistrer');
      expect(find.textContaining('Rechargez'), findsOneWidget);
      expect(find.text('Recharger la fiche'), findsOneWidget);
    });
  });

  group('formulaire lot', () {
    Finder reference() => find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == 'Ex : A-12',
    );
    Finder field(String hint) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.hintText == hint,
    );

    testWidgets('référence déjà prise : message sous le champ', (tester) async {
      final server = PropertiesApi();
      server.script['POST /units'] = [
        apiProblem(
          'agency/properties/problem_unit_reference_taken',
          status: 409,
        ),
      ];
      await openProperties(
        tester,
        route: RouteName.agencyUnitForm,
        arguments: const UnitFormArgs(
          propertyId: propertyRoy,
          propertyName: 'Résidence Roy',
        ),
        server: server,
      );
      await tester.enterText(reference(), 'A-1');
      await tapText(tester, 'Créer l’unité');
      expect(find.textContaining('porte déjà cette référence'), findsOneWidget);
    });

    testWidgets('surface « 68,5 » envoyée en centièmes entiers', (
      tester,
    ) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyUnitForm,
        arguments: const UnitFormArgs(
          propertyId: propertyRoy,
          propertyName: 'Résidence Roy',
        ),
      );
      await tester.enterText(reference(), 'A-7');
      await tapText(tester, 'Ajouter des détails · 6 champs facultatifs');
      await tester.enterText(field('0,00'), '68,5');
      await tapText(tester, 'Créer l’unité');
      final body = bodyOf(writesOf(app).single);
      expect(body['surface_hundredths'], 6850);
      expect(body['reference'], 'A-7');
      expect(body['property_id'], propertyRoy);
    });

    testWidgets('référence vide : contrôle local, aucune requête', (
      tester,
    ) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyUnitForm,
        arguments: const UnitFormArgs(
          propertyId: propertyRoy,
          propertyName: 'Résidence Roy',
        ),
      );
      await tapText(tester, 'Créer l’unité');
      expect(find.text('Ce champ est requis'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });
  });
}
