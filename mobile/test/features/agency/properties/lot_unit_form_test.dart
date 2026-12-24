import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/properties/models/drafts.dart';
import 'package:eguardimmo/features/agency/properties/widgets/lot_controls.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/harness.dart';
import 'lot_overflow.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

const _typeApartment = '01a1ef81-4fac-7000-8000-000000000001';

Future<(Harness, PropertiesApi)> _edit(
  WidgetTester tester, {
  PropertiesApi? server,
}) => openProperties(
  tester,
  route: RouteName.agencyUnitForm,
  arguments: const UnitFormArgs(unitId: unitA1),
  server: server,
);

Future<(Harness, PropertiesApi)> _create(
  WidgetTester tester, {
  UnitFormArgs args = const UnitFormArgs(
    propertyId: propertyRoy,
    propertyName: 'Résidence Roy',
  ),
  PropertiesApi? server,
}) => openProperties(
  tester,
  route: RouteName.agencyUnitForm,
  arguments: args,
  server: server,
);

Finder _input(String hint, {int at = 0}) => find
    .byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.hintText == hint,
    )
    .at(at);

Future<void> _type(WidgetTester tester, String hint, String text) async {
  await tester.ensureVisible(_input(hint));
  await tester.enterText(_input(hint), text);
  await tester.pump();
}

String _value(WidgetTester tester, String hint) =>
    tester.widget<TextField>(_input(hint)).controller!.text;

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text).hitTestable();
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  group('66 · modifier l’unité', () {
    testWidgets('formulaire prérempli depuis le lot', (tester) async {
      await _edit(tester);
      expect(find.text('Modifier l’unité'), findsOneWidget);
      expect(find.text('Appartement'), findsOneWidget);
      expect(_value(tester, 'Ex : APT-A1'), 'A-1');
      expect(_value(tester, 'Ex : 2'), '0');
      expect(_value(tester, 'Ex : 25,5'), '68,50');
      expect(find.text('2 photos enregistrées'), findsOneWidget);
      expect(find.text('Pièces et équipements'), findsOneWidget);
      expect(find.text('Pièces'), findsWidgets);
      expect(find.text('Balcon'), findsOneWidget);
      expect(find.textContaining('le lot ne porte aucun montant'), findsOne);
      expect(find.text('Sauvegarder'), findsOneWidget);
    });

    testWidgets('sauvegarde : version, champs libres et étiquettes gardés', (
      tester,
    ) async {
      final (app, _) = await _edit(tester);
      await _type(tester, 'Ex : APT-A1', 'A-1B');
      await _tap(tester, 'Sauvegarder');
      final patch = writesOf(app).single;
      expect(patch.method, 'PATCH');
      final body = bodyOf(patch);
      expect(body['lock_version'], 4);
      expect(body['reference'], 'A-1B');
      expect(body['surface_hundredths'], 6850);
      expect(body['custom_fields'], {'orientation': 'sud'});
      expect(body['tag_ids'], ['01a1ef81-4fad-7000-8000-000000000001']);
      final characteristics = body['characteristics']! as Map;
      expect(characteristics['rooms'], 3);
      expect(characteristics['has_balcony'], true);
      expect(characteristics['heating_mode'], 'collectif');
      expect(find.text('Modifier l’unité'), findsNothing);
    });

    testWidgets('compteur et interrupteur modifient les caractéristiques', (
      tester,
    ) async {
      final (app, _) = await _edit(tester);
      await tester.tap(find.bySemanticsLabel('Plus : Pièces'));
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Balcon'));
      await tester.pump();
      await _tap(tester, 'Sauvegarder');
      final characteristics =
          bodyOf(writesOf(app).single)['characteristics']! as Map;
      expect(characteristics['rooms'], 4);
      expect(characteristics['has_balcony'], false);
    });

    testWidgets('plafond du compteur : message, valeur inchangée', (
      tester,
    ) async {
      await _edit(tester);
      final plus = find.bySemanticsLabel('Plus : Salles de bain');
      for (var i = 0; i < 51; i++) {
        await tester.tap(plus);
        await tester.pump();
      }
      expect(
        find.text('Salles de bain : 50 au maximum par unité.'),
        findsOneWidget,
      );
    });

    testWidgets('validations locales : aucune requête', (tester) async {
      final (app, _) = await _edit(tester);
      await _type(tester, 'Ex : APT-A1', '');
      await _type(tester, 'Ex : 2', '400');
      await _type(tester, 'Ex : 25,5', '12,345');
      await _tap(tester, 'Sauvegarder');
      expect(find.text('La référence est requise'), findsOneWidget);
      expect(
        find.text('L’étage doit être compris entre -20 et 300.'),
        findsOneWidget,
      );
      expect(find.text('Superficie invalide (exemple : 25,5)'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('référence trop longue refusée', (tester) async {
      final (app, _) = await _edit(tester);
      await _type(tester, 'Ex : APT-A1', 'R' * 61);
      await _tap(tester, 'Sauvegarder');
      expect(
        find.text('La référence est limitée à 60 caractères'),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('référence déjà prise : message sous le champ', (tester) async {
      final server = PropertiesApi();
      server.script['PATCH /units/$unitA1'] = [
        apiProblem(
          'agency/properties/problem_unit_reference_taken',
          status: 409,
        ),
      ];
      await _edit(tester, server: server);
      await _tap(tester, 'Sauvegarder');
      expect(
        find.text('Cette référence est déjà utilisée par un autre lot.'),
        findsOneWidget,
      );
    });

    testWidgets('409 de version : rechargement proposé', (tester) async {
      final server = PropertiesApi();
      server.script['PATCH /units/$unitA1'] = [
        apiProblem(
          'agency/properties/problem_unit_version_conflict',
          status: 409,
        ),
      ];
      await _edit(tester, server: server);
      await _tap(tester, 'Sauvegarder');
      expect(find.text('Recharger la fiche'), findsOneWidget);
    });

    testWidgets('annexe : unité de rattachement obligatoire', (tester) async {
      final (app, _) = await _edit(tester);
      await tester.tap(find.byType(LotSwitch).first);
      await tester.pumpAndSettle();
      expect(find.text('Choisir l’unité'), findsOneWidget);
      await _tap(tester, 'Sauvegarder');
      expect(find.text('Choisissez l’unité de rattachement'), findsOneWidget);
      expect(writesOf(app), isEmpty);
      await _tap(tester, 'Choisir l’unité');
      await _tap(tester, 'A-2');
      await _tap(tester, 'Sauvegarder');
      expect(bodyOf(writesOf(app).single)['parent_unit_id'], unitA2);
    });

    testWidgets('« Gérer » ouvre les images du lot', (tester) async {
      await _edit(tester);
      await _tap(tester, 'Gérer');
      expect(find.text('Modifier l’unité'), findsNothing);
      expect(find.text('Photos'), findsWidgets);
    });

    testWidgets('type changé : caractéristiques du nouveau type', (
      tester,
    ) async {
      final (app, _) = await _edit(tester);
      await _tap(tester, 'Appartement');
      await _tap(tester, 'Parking');
      expect(find.text('Caractéristiques du parking'), findsOneWidget);
      expect(find.text('Borne de recharge'), findsOneWidget);
      await _tap(tester, 'Sauvegarder');
      final body = bodyOf(writesOf(app).single);
      expect(body['unit_type_term_id'], isNot(_typeApartment));
      expect((body['characteristics']! as Map).containsKey('rooms'), false);
    });

    testWidgets('375 et 320 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        route: RouteName.agencyUnitForm,
        arguments: const UnitFormArgs(unitId: unitA1),
      );
    });
  });

  group('70 · nouvelle unité', () {
    testWidgets('formulaire vide, champs requis comptés', (tester) async {
      await _create(tester);
      expect(find.text('Nouvelle unité'), findsOneWidget);
      expect(find.text('Dernière unité'), findsOneWidget);
      expect(find.text('En série'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('Appartement'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('champ requis'), findsOneWidget);
      expect(find.text('Créer l’unité'), findsOneWidget);
      expect(find.text('Ex : 2'), findsNothing);
      expect(find.text('Ajouter des détails · 6 champs facultatifs'), findsOne);
    });

    testWidgets('création : corps envoyé, fermeture', (tester) async {
      final (app, _) = await _create(tester);
      await _type(tester, 'Ex : A-12', 'A-12');
      await _tap(tester, 'Ajouter des détails · 6 champs facultatifs');
      await _type(tester, 'Ex : 2', '3');
      await _type(tester, '0,00', '25,5');
      await _type(tester, 'Ex : 1998', '2005');
      await tester.tap(find.bySemanticsLabel('Balcon'));
      await tester.pump();
      await _tap(tester, 'Créer l’unité');
      final post = writesOf(app).single;
      expect(post.method, 'POST');
      final body = bodyOf(post);
      expect(body['property_id'], propertyRoy);
      expect(body['unit_type_term_id'], _typeApartment);
      expect(body['reference'], 'A-12');
      expect(body['floor'], 3);
      expect(body['surface_hundredths'], 2550);
      expect(body['parent_unit_id'], isNull);
      expect(body['custom_fields'], isEmpty);
      expect(body['tag_ids'], isEmpty);
      final characteristics = body['characteristics']! as Map;
      expect(characteristics['construction_year'], 2005);
      expect(characteristics['has_balcony'], true);
      expect(find.text('Nouvelle unité'), findsNothing);
    });

    testWidgets('sans propriété ni référence : erreurs, aucune requête', (
      tester,
    ) async {
      final (app, _) = await _create(tester, args: const UnitFormArgs());
      expect(find.text('2'), findsOneWidget);
      await _tap(tester, 'Créer l’unité');
      expect(find.text('Choisissez une propriété'), findsOneWidget);
      expect(find.text('Ce champ est requis'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('propriété choisie par recherche', (tester) async {
      final (app, _) = await _create(tester, args: const UnitFormArgs());
      await _tap(tester, 'Choisir la propriété');
      await _tap(tester, 'Villa des Pins');
      expect(find.text('Villa des Pins'), findsOneWidget);
      await _type(tester, 'Ex : A-12', 'V-2');
      await _tap(tester, 'Créer l’unité');
      expect(bodyOf(writesOf(app).single)['property_id'], propertyVilla);
    });

    testWidgets('contrôles de saisie : étage, superficie, composition', (
      tester,
    ) async {
      final (app, _) = await _create(tester);
      await _type(tester, 'Ex : A-12', 'A-12');
      await _tap(tester, 'Ajouter des détails · 6 champs facultatifs');
      await _type(tester, 'Ex : 2', '301');
      await _type(tester, '0,00', '0');
      await _type(tester, 'Ex : 1998', '999');
      await _tap(tester, 'Créer l’unité');
      expect(find.text('Étage compris entre -20 et 300'), findsOneWidget);
      expect(find.text('Superficie supérieure à 0'), findsOneWidget);
      expect(
        find.text(
          'Valeurs invalides : nombres entiers, année entre 1000 et 2200',
        ),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('annexe : unité de rattachement choisie dans le bien', (
      tester,
    ) async {
      final (app, _) = await _create(tester);
      await _type(tester, 'Ex : A-12', 'P-9');
      await tester.tap(find.bySemanticsLabel('Annexe d’une autre unité'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Créer l’unité');
      expect(find.text('Choisissez l’unité de rattachement'), findsOneWidget);
      await _tap(tester, 'Choisir l’unité');
      await _tap(tester, 'A-1');
      await _tap(tester, 'Créer l’unité');
      expect(bodyOf(writesOf(app).single)['parent_unit_id'], unitA1);
    });

    testWidgets('annexe sans propriété : consigne', (tester) async {
      await _create(tester, args: const UnitFormArgs());
      await tester.tap(find.bySemanticsLabel('Annexe d’une autre unité'));
      await tester.pumpAndSettle();
      expect(find.text('Choisissez d’abord la propriété.'), findsOneWidget);
    });

    testWidgets('maison à lot unique : message dédié', (tester) async {
      final server = PropertiesApi();
      server.script['POST /units'] = [
        apiProblem('agency/properties/problem_house_single_unit', status: 409),
      ];
      await _create(tester, server: server);
      await _type(tester, 'Ex : A-12', 'A-12');
      await _tap(tester, 'Créer l’unité');
      expect(
        find.text(
          'Une maison ne compte qu’un seul lot principal actif. Créez cette unité comme annexe.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('référence déjà prise : message sous le champ', (tester) async {
      final server = PropertiesApi();
      server.script['POST /units'] = [
        apiProblem(
          'agency/properties/problem_unit_reference_taken',
          status: 409,
        ),
      ];
      await _create(tester, server: server);
      await _type(tester, 'Ex : A-12', 'A-1');
      await _tap(tester, 'Créer l’unité');
      expect(
        find.text('Une autre unité de ce site porte déjà cette référence.'),
        findsOneWidget,
      );
    });

    testWidgets('type Parking : numéro de place et options', (tester) async {
      final (app, _) = await _create(tester);
      await _tap(tester, 'Appartement');
      await _tap(tester, 'Parking');
      expect(find.text('Borne de recharge'), findsOneWidget);
      await _type(tester, 'Ex : A-12', 'PK-1');
      await _tap(tester, 'Ajouter des détails · 6 champs facultatifs');
      await _type(tester, 'Ex : 07', '07');
      await _tap(tester, 'Créer l’unité');
      final characteristics =
          bodyOf(writesOf(app).single)['characteristics']! as Map;
      expect(characteristics['spot_number'], '07');
      expect(characteristics['covered'], false);
    });

    testWidgets('« Dernière unité » copie la dernière unité et s’annule', (
      tester,
    ) async {
      await _create(tester);
      await _tap(tester, 'Dernière unité');
      expect(
        find.text('Copie de P-1, référence suivante proposée.'),
        findsOneWidget,
      );
      expect(_value(tester, 'Ex : A-12'), 'P-2');
      await _tap(tester, 'Annuler');
      expect(_value(tester, 'Ex : A-12'), '');
      expect(find.text('Appartement'), findsOneWidget);
    });

    testWidgets('« En série » reste ouvert avec la référence suivante', (
      tester,
    ) async {
      final (app, _) = await _create(tester);
      await _tap(tester, 'En série');
      expect(_value(tester, 'Ex : A-12'), 'P-2');
      await _tap(tester, 'Créer l’unité');
      expect(writesOf(app), hasLength(1));
      expect(find.text('Nouvelle unité'), findsOneWidget);
      expect(_value(tester, 'Ex : A-12'), 'A-3');
    });

    testWidgets('375 et 320 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        route: RouteName.agencyUnitForm,
        arguments: const UnitFormArgs(
          propertyId: propertyRoy,
          propertyName: 'Résidence Roy',
        ),
      );
    });
  });
}
