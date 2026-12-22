import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/properties/models/property_kind.dart';
import 'package:eguardimmo/features/agency/properties/models/property_wizard_args.dart';
import 'package:eguardimmo/features/agency/ui/ag_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'lot_overflow.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

const _linked = '01a1ef81-6a00-7000-8000-0000000000b1';

Finder _field(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  PropertyKind kind = PropertyKind.apartment,
  String? unitId,
  PropertiesApi? server,
  FakePhotoPicker? picker,
  Size size = const Size(390, 1400),
}) => openProperties(
  tester,
  route: RouteName.agencyPropertyWizard,
  arguments: PropertyWizardArgs(kind: kind, unitId: unitId),
  server: server,
  picker: picker,
  size: size,
);

Future<void> _enter(WidgetTester tester, String hint, String text) async {
  await tester.enterText(_field(hint), text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String label) async {
  final finder = find.text(label).hitTestable();
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Future<void> _fillDetails(WidgetTester tester) async {
  await _enter(tester, 'Ex : 12 rue Émile Zola', '12 rue Zola');
  await _enter(tester, 'Ex : 94450', '69110');
  await _enter(tester, 'Ex : Limeil-Brévannes', 'Sainte-Foy');
  await _enter(tester, 'Ex : Appartement lumineux', 'Appartement Zola');
  await _enter(tester, 'Ex : 85,5', '45,5');
}

Future<void> _walkToGallery(WidgetTester tester) async {
  await _fillDetails(tester);
  await _tap(tester, 'Suivant');
  await _enter(tester, 'Ex : 750', '75000');
  await _tap(tester, 'Suivant');
  await tester.tap(find.bySemanticsLabel('Ajouter : Capacité d’accueil'));
  await tester.pumpAndSettle();
  await _tap(tester, 'Suivant');
  await _tap(tester, 'Suivant');
}

Future<void> _addPhoto(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Ajouter des photos'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Choisir dans la galerie'));
  await tester.pumpAndSettle();
}

Iterable<String> _paths(Harness app) => [
  for (final call in writesOf(app)) '${call.method} ${call.path}',
];

int _count(Harness app, String suffix) =>
    _paths(app).where((path) => path.endsWith(suffix)).length;

FakePhotoPicker _picker() =>
    FakePhotoPicker((bytes: pngHeader(), name: 'salon.png'));

void main() {
  group('61 · assistant de création', () {
    testWidgets('titre du type, cinq étapes, première étape', (tester) async {
      await _open(tester, kind: PropertyKind.house);
      expect(find.text('Maison'), findsNWidgets(2));
      for (final step in ['Détails', 'Prix', 'Pièces', 'Plus', 'Galerie']) {
        expect(find.text(step), findsOneWidget, reason: step);
      }
      expect(find.text('Catégorie de l’annonce'), findsWidgets);
      expect(find.text('Suivant'), findsOneWidget);
      expect(find.text('Précédent'), findsNothing);
      expect(find.text('Type de propriété'), findsNothing);
    });

    testWidgets('un immeuble n’a que l’étape Détails', (tester) async {
      await _open(tester, kind: PropertyKind.building);
      expect(find.text('Prix'), findsNothing);
      expect(find.text('Ajouter'), findsOneWidget);
      expect(find.text('Superficie (m²)'), findsNothing);
    });

    testWidgets('validation de l’étape Détails, champ par champ', (
      tester,
    ) async {
      await _open(tester);
      await _tap(tester, 'Suivant');
      expect(
        find.text('Veuillez renseigner l’adresse de l’annonce.'),
        findsOneWidget,
      );
      expect(find.text('Code postal invalide (5 chiffres).'), findsOneWidget);
      expect(find.text('Veuillez renseigner la ville.'), findsOneWidget);
      expect(find.text('Veuillez saisir un titre.'), findsOneWidget);
      expect(
        find.text('Superficie invalide (exemple : 85,5).'),
        findsOneWidget,
      );
      await _enter(tester, 'Ex : 85,5', '9000');
      await _tap(tester, 'Suivant');
      expect(
        find.text('La superficie ne peut pas dépasser 5 000 m².'),
        findsOneWidget,
      );
      expect(find.text('Prix'), findsOneWidget);
      expect(find.text('Précédent'), findsNothing);
    });

    testWidgets('validation du prix et du séjour minimum', (tester) async {
      await _open(tester);
      await _fillDetails(tester);
      await _tap(tester, 'Suivant');
      await _tap(tester, 'Suivant');
      expect(find.text('Montant invalide.'), findsOneWidget);
      await _enter(tester, 'Ex : 750', '-5');
      await _tap(tester, 'Suivant');
      expect(find.text('Le montant ne peut pas être négatif.'), findsOneWidget);
      await _tap(tester, 'À la nuitée');
      await _enter(tester, 'Ex : 750', '25000');
      await _tap(tester, 'Suivant');
      expect(find.text('Entre 1 et 365 nuits.'), findsOneWidget);
      await _enter(tester, 'Ex : 2', '2');
      await _tap(tester, 'Suivant');
      expect(find.text('Capacité d’accueil'), findsOneWidget);
      expect(
        find.textContaining('Indiquez la capacité d’accueil'),
        findsOneWidget,
      );
      await _tap(tester, 'Précédent');
      expect(
        find.textContaining('Séjour minimum (nuits)', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('création : site, lot, annonce liée au lot, puis photo', (
      tester,
    ) async {
      final (app, _) = await _open(tester, picker: _picker());
      await _walkToGallery(tester);
      await _tap(tester, 'Ajouter');
      expect(
        find.text('Veuillez ajouter une image principale pour cette annonce.'),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
      await _addPhoto(tester);
      expect(find.text('Principale'), findsOneWidget);
      await _tap(tester, 'Ajouter');

      final writes = writesOf(app);
      expect(writes.map((call) => call.method), everyElement('POST'));
      expect(writes[0].path, endsWith('/properties'));
      final site = bodyOf(writes[0]);
      expect(site['name'], 'Appartement Zola');
      expect(site['type'], 'building');
      expect(site['address'], containsPair('postal_code', '69110'));
      expect(writes[1].path, endsWith('/units'));
      final unit = bodyOf(writes[1]);
      expect(unit['property_id'], propertyVilla);
      expect(unit['surface_hundredths'], 4550);
      expect(writes[2].path, endsWith('/listings'));
      final listing = bodyOf(writes[2]);
      expect(listing['unit_id'], unitA2);
      expect(listing['kind'], 'long_term');
      expect(listing['price_minor'], 75000);
      expect(listing['capacity'], 1);
      expect(listing['area_m2'], 46);
      expect(writes[3].path, endsWith('/listings/$_linked/photos'));
      expect(find.text('Suivant'), findsNothing);
      expect(find.text('Ajouter'), findsNothing);
    });

    testWidgets('depuis le choix du type : la fiche du lot créé s’ouvre', (
      tester,
    ) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyPropertyType,
        picker: _picker(),
        size: const Size(390, 1400),
      );
      await _tap(tester, 'Continuer : Appartement');
      await _walkToGallery(tester);
      await _addPhoto(tester);
      await _tap(tester, 'Ajouter');
      expect(app.router.current.name, RouteName.agencyUnit);
      expect(find.text('A-2'), findsWidgets);
    });

    testWidgets('échec de l’annonce : reprise sans recréer site ni lot', (
      tester,
    ) async {
      final api = PropertiesApi();
      api.script['POST /listings'] = [
        apiProblem(
          'agency/properties/problem_listing_unit_already_listed',
          status: 422,
        ),
      ];
      final (app, _) = await _open(tester, server: api, picker: _picker());
      await _walkToGallery(tester);
      await _addPhoto(tester);
      await _tap(tester, 'Ajouter');

      expect(
        find.textContaining('L’annonce n’a pas pu être enregistrée'),
        findsOneWidget,
      );
      expect(find.textContaining('a déjà une annonce active'), findsOneWidget);
      expect(find.text('Site : enregistré'), findsOneWidget);
      expect(find.text('Lot : enregistré'), findsOneWidget);
      expect(find.text('Annonce : échec'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(_count(app, '/properties'), 1);
      expect(_count(app, '/units'), 1);
      expect(_count(app, '/listings'), 1);

      await _tap(tester, 'Réessayer');
      expect(_count(app, '/properties'), 1, reason: 'site non recréé');
      expect(_count(app, '/units'), 1, reason: 'lot non recréé');
      expect(_count(app, '/listings'), 2);
      expect(_count(app, '/photos'), 1);
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('échec des photos : seules les photos sont renvoyées', (
      tester,
    ) async {
      final api = PropertiesApi();
      api.script['POST /listings/$_linked/photos'] = [
        apiProblem('agency/properties/problem_unit_photos_limit', status: 422),
      ];
      final (app, _) = await _open(tester, server: api, picker: _picker());
      await _walkToGallery(tester);
      await _addPhoto(tester);
      await _tap(tester, 'Ajouter');
      expect(
        find.textContaining('Les photos n’ont pas toutes pu être envoyées'),
        findsOneWidget,
      );
      expect(find.text('Photos : échec'), findsOneWidget);
      await _tap(tester, 'Réessayer');
      expect(_count(app, '/listings'), 1, reason: 'annonce non recréée');
      expect(_count(app, '/photos'), 2);
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('erreur serveur par champ : retour à l’étape concernée', (
      tester,
    ) async {
      final api = PropertiesApi();
      api.script['POST /properties'] = [
        apiProblem('agency/properties/problem_validation_address', status: 422),
      ];
      final (app, _) = await _open(tester, server: api, picker: _picker());
      await _walkToGallery(tester);
      await _addPhoto(tester);
      await _tap(tester, 'Ajouter');
      expect(find.text('La ville est invalide.'), findsOneWidget);
      expect(find.text('Détails'), findsOneWidget);
      expect(
        find.textContaining('Le site n’a pas pu être enregistré'),
        findsOneWidget,
      );
      expect(_count(app, '/units'), 0);
      await _enter(tester, 'Ex : Limeil-Brévannes', 'Lyon');
      expect(find.text('La ville est invalide.'), findsNothing);
    });

    testWidgets(
      '« Précédent » et pastille d’étape faite reviennent en arrière',
      (tester) async {
        await _open(tester);
        await _fillDetails(tester);
        await _tap(tester, 'Suivant');
        expect(find.text('Précédent'), findsOneWidget);
        await _tap(tester, 'Précédent');
        expect(find.text('Appartement Zola'), findsOneWidget);
        await _tap(tester, 'Suivant');
        await _enter(tester, 'Ex : 750', '1200');
        await _tap(tester, 'Suivant');
        await tester.tap(find.bySemanticsLabel(RegExp('^Détails')));
        await tester.pumpAndSettle();
        expect(find.text('12 rue Zola'), findsOneWidget);
      },
    );

    testWidgets('320 et 375 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        route: RouteName.agencyPropertyWizard,
        arguments: const PropertyWizardArgs(),
      );
    });

    testWidgets('arguments invalides : écran d’erreur', (tester) async {
      await _open(tester, unitId: 'pas-un-uuid');
      expect(find.text('Suivant'), findsNothing);
    });
  });

  group('62 · édition', () {
    testWidgets('retrouve le lot, son site et son annonce par unit_id', (
      tester,
    ) async {
      final (app, _) = await _open(tester, unitId: unitA1);
      expect(find.text('Édition'), findsOneWidget);
      expect(find.text('Type de propriété'), findsOneWidget);
      expect(find.text('Appartement'), findsWidgets);
      expect(find.text('Appartement Roy A-1'), findsOneWidget);
      final lookup = app.api.calls.singleWhere(
        (call) =>
            call.path.endsWith('/listings') && call.query?['unit_id'] != null,
      );
      expect(lookup.query, containsPair('unit_id', unitA1));
    });

    testWidgets('sauvegarde : lot et annonce mis à jour avec leur version', (
      tester,
    ) async {
      final (app, _) = await _open(tester, unitId: unitA1);
      await _enter(tester, 'Ex : Appartement lumineux', 'Nouveau titre');
      await _tap(tester, 'Suivant');
      await _tap(tester, 'Suivant');
      await _tap(tester, 'Suivant');
      await _tap(tester, 'Suivant');
      expect(find.text('Sauvegarder'), findsOneWidget);
      await _tap(tester, 'Sauvegarder');
      final writes = writesOf(app);
      expect(writes, hasLength(1));
      expect(writes.single.method, 'PATCH');
      expect(writes.single.path, endsWith('/listings/$_linked'));
      final listing = bodyOf(writes.single);
      expect(listing['lock_version'], 3);
      expect(listing['title'], 'Nouveau titre');
      expect(listing.containsKey('unit_id'), isFalse);
      expect(listing.containsKey('kind'), isFalse);
      expect(find.text('Sauvegarder'), findsNothing);
    });

    testWidgets('sans modification : aucune écriture inutile', (tester) async {
      final (app, _) = await _open(tester, unitId: unitA1);
      for (var i = 0; i < 4; i++) {
        await _tap(tester, 'Suivant');
      }
      await _tap(tester, 'Sauvegarder');
      expect(writesOf(app), isEmpty);
    });

    testWidgets('suppression d’une photo envoyée', (tester) async {
      final (app, _) = await _open(tester, unitId: unitA1);
      for (var i = 0; i < 4; i++) {
        await _tap(tester, 'Suivant');
      }
      await tester.tap(find.byIcon(AgIcons.close));
      await tester.pumpAndSettle();
      final delete = writesOf(app).single;
      expect(delete.method, 'DELETE');
      expect(
        delete.path,
        endsWith(
          '/listings/$_linked/photos/01a1ef81-6c00-7000-8000-0000000000d1',
        ),
      );
      expect(find.text('Image supprimée avec succès'), findsOneWidget);
      await _tap(tester, 'Sauvegarder');
      expect(
        find.text('Veuillez ajouter une image principale pour cette annonce.'),
        findsOneWidget,
      );
    });

    testWidgets('lot sans annonce : elle est créée et liée au lot', (
      tester,
    ) async {
      final api = PropertiesApi();
      api.script['GET /listings'] = [
        propertiesFixture('listings_for_unit_empty'),
      ];
      final (app, _) = await _open(
        tester,
        unitId: unitA1,
        server: api,
        picker: _picker(),
      );
      expect(find.text('Édition'), findsOneWidget);
      await _enter(tester, 'Ex : Appartement lumineux', 'Annonce A-1');
      await _tap(tester, 'Suivant');
      await _enter(tester, 'Ex : 750', '90000');
      await _tap(tester, 'Suivant');
      await tester.tap(find.bySemanticsLabel('Ajouter : Capacité d’accueil'));
      await tester.pumpAndSettle();
      await _tap(tester, 'Suivant');
      await _tap(tester, 'Suivant');
      await _addPhoto(tester);
      await _tap(tester, 'Sauvegarder');
      final created = writesOf(app).firstWhere(
        (call) => call.method == 'POST' && call.path.endsWith('/listings'),
      );
      expect(bodyOf(created)['unit_id'], unitA1);
      expect(_count(app, '/photos'), 1);
    });

    testWidgets('chargement en échec : message et reprise', (tester) async {
      final api = PropertiesApi();
      api.script['GET /units/$unitA1'] = [networkFailure()];
      await _open(tester, unitId: unitA1, server: api);
      expect(find.text('Chargement impossible'), findsOneWidget);
      await _tap(tester, 'Réessayer');
      expect(find.text('Édition'), findsOneWidget);
    });

    testWidgets('320 et 375 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        route: RouteName.agencyPropertyWizard,
        arguments: const PropertyWizardArgs(unitId: unitA1),
      );
    });
  });
}
