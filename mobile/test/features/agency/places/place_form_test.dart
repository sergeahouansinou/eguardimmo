import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/places/models/place_draft.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../properties/properties_api.dart';
import '../properties/properties_harness.dart';

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  PlaceFormArgs args = const PlaceFormArgs(defaultCountry: 'FR'),
  PropertiesApi? server,
  Size size = const Size(390, 2000),
  double textScale = 1,
}) => openProperties(
  tester,
  route: RouteName.agencyPlaceForm,
  arguments: args,
  server: server,
  size: size,
  textScale: textScale,
);

Finder _input(int index) => find.byType(TextField).at(index);

void _clipboard(String? text) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          return text == null ? null : <String, Object?>{'text': text};
        }
        return null;
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );
}

Map<String, Object?> _detailWithUnits(String id, int count) {
  final json = apiObject('agency/properties/property_villa');
  final data = Map<String, Object?>.of(json['data']! as Map<String, Object?>);
  data['active_units_count'] = count;
  return {'data': data};
}

void main() {
  group('73 · nouvel emplacement', () {
    testWidgets('affiche les champs, la barre de remplissage et le pied', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Localisation'), findsOneWidget);
      expect(find.text('Piquer'), findsOneWidget);
      expect(find.text('Ma position'), findsOneWidget);
      expect(find.text('Coller'), findsOneWidget);
      expect(find.text('Dicter'), findsOneWidget);
      expect(find.text('Piquer sur la carte'), findsOneWidget);
      expect(
        find.textContaining('Renseignez l’adresse du site'),
        findsOneWidget,
      );
      expect(find.text('Ex : Résidence Les Palmiers'), findsOneWidget);
      expect(find.text('France (FR)'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('champs requis'), findsOneWidget);
      expect(find.text('Sauvegarder'), findsOneWidget);
    });

    testWidgets('sauvegarder à vide signale les champs requis', (tester) async {
      final (app, _) = await _open(tester);
      await tapText(tester, 'Sauvegarder');
      expect(find.text('Ce champ est requis'), findsNWidgets(4));
      expect(writesOf(app), isEmpty);
    });

    testWidgets('saisie complète : création envoyée', (tester) async {
      final (app, _) = await _open(tester);
      await tester.enterText(_input(0), 'Résidence Émile Zola');
      await tester.tap(find.text('Maison'));
      await tester.pumpAndSettle();
      await tester.enterText(_input(1), '7 rue Émile Zola');
      await tester.enterText(_input(2), 'Bâtiment B');
      await tester.enterText(_input(3), '94450');
      await tester.enterText(_input(4), 'Limeil-Brévannes');
      await tester.pumpAndSettle();
      expect(find.text('champs requis'), findsNothing);
      await tapText(tester, 'Sauvegarder');
      final body = bodyOf(writesOf(app).single);
      expect(body['name'], 'Résidence Émile Zola');
      expect(body['type'], 'house');
      expect(body['address'], {
        'line1': '7 rue Émile Zola',
        'line2': 'Bâtiment B',
        'postal_code': '94450',
        'city': 'Limeil-Brévannes',
        'country': 'FR',
      });
    });

    testWidgets('choix du pays dans la feuille', (tester) async {
      await _open(tester, size: const Size(390, 800));
      await tester.tap(find.text('France (FR)'));
      await tester.pumpAndSettle();
      expect(find.text('Choisir un pays'), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('Belgique'),
        find.byType(ListView).last,
        const Offset(0, -200),
      );
      await tester.tap(find.text('Belgique'));
      await tester.pumpAndSettle();
      expect(find.text('Belgique (BE)'), findsOneWidget);
    });

    testWidgets('Coller découpe l’adresse puis Annuler la retire', (
      tester,
    ) async {
      _clipboard(
        'Résidence Les Palmiers\n12 rue de Bellevue, 94470 Boissy-Saint-Léger',
      );
      await _open(tester);
      await tester.tap(find.text('Coller'));
      await tester.pumpAndSettle();
      expect(find.text('Adresse découpée automatiquement.'), findsOneWidget);
      expect(
        tester.widget<TextField>(_input(1)).controller!.text,
        '12 rue de Bellevue',
      );
      expect(tester.widget<TextField>(_input(3)).controller!.text, '94470');
      expect(
        tester.widget<TextField>(_input(4)).controller!.text,
        'Boissy-Saint-Léger',
      );
      expect(find.text('champs requis'), findsNothing);
      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(_input(1)).controller!.text, isEmpty);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('Coller sans adresse reconnue prévient', (tester) async {
      _clipboard(null);
      await _open(tester);
      await tester.tap(find.text('Coller'));
      await tester.pumpAndSettle();
      expect(
        find.text('Aucune adresse reconnue dans le presse-papiers'),
        findsOneWidget,
      );
    });

    testWidgets('Ma position sans service : message explicite', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Ma position'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Position indisponible'), findsOneWidget);
    });

    testWidgets('422 : erreur serveur sous le champ', (tester) async {
      final server = PropertiesApi();
      server.script['POST /properties'] = [
        apiProblem('agency/properties/problem_validation_address', status: 422),
      ];
      await _open(tester, server: server);
      await tester.enterText(_input(0), 'Résidence Roy');
      await tester.enterText(_input(1), '12 rue des Lilas');
      await tester.enterText(_input(3), '69003');
      await tester.enterText(_input(4), 'Lyon');
      await tapText(tester, 'Sauvegarder');
      expect(find.text('La ville est invalide.'), findsOneWidget);
    });

    testWidgets('Piquer ouvre la carte', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Piquer'));
      await tester.pumpAndSettle();
      expect(find.text('Adresse sur la carte'), findsOneWidget);
    });
  });

  group('74 · modification', () {
    PlaceFormArgs edit([String id = propertyRoy]) => PlaceFormArgs(placeId: id);

    testWidgets('champs préremplis et pied de modification', (tester) async {
      await _open(tester, args: edit());
      expect(find.text('Emplacement'), findsOneWidget);
      expect(find.text('Repositionner'), findsOneWidget);
      expect(find.text('Repositionner sur la carte'), findsOneWidget);
      expect(find.text('Résidence Roy'), findsOneWidget);
      expect(find.text('12 rue des Lilas'), findsOneWidget);
      expect(find.text('69003'), findsOneWidget);
      expect(find.text('Lyon'), findsOneWidget);
      expect(find.text('Ma position'), findsNothing);
      expect(
        find.textContaining('Les unités rattachées gardent'),
        findsOneWidget,
      );
      expect(find.text('Enregistrer les modifications'), findsOneWidget);
      expect(find.text('Archiver l’emplacement'), findsOneWidget);
    });

    testWidgets('enregistrer envoie la version et conserve les champs', (
      tester,
    ) async {
      final (app, _) = await _open(tester, args: edit());
      await tester.enterText(_input(0), 'Résidence Roy II');
      await tapText(tester, 'Enregistrer les modifications');
      final patch = writesOf(app).single;
      expect(patch.method, 'PATCH');
      final body = bodyOf(patch);
      expect(body['name'], 'Résidence Roy II');
      expect(body['lock_version'], 3);
      expect(body['custom_fields'], {
        'syndic_ref': 'SY-204',
        'floors_count': 5,
      });
      expect(find.text('Emplacement modifié'), findsOneWidget);
    });

    testWidgets('champ vidé : refus local sans appel', (tester) async {
      final (app, _) = await _open(tester, args: edit());
      await tester.enterText(_input(1), '');
      await tapText(tester, 'Enregistrer les modifications');
      expect(find.text('Ce champ est requis'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('409 de version : proposition de recharger', (tester) async {
      final server = PropertiesApi();
      server.script['PATCH /properties/$propertyRoy'] = [
        apiProblem(
          'agency/properties/problem_property_version_conflict',
          status: 409,
        ),
      ];
      await _open(tester, args: edit(), server: server);
      await tester.enterText(_input(0), 'Autre nom');
      await tapText(tester, 'Enregistrer les modifications');
      expect(find.textContaining('Rechargez'), findsOneWidget);
      await tapText(tester, 'Recharger la fiche');
      expect(find.text('Résidence Roy'), findsOneWidget);
    });

    testWidgets('archiver refusé tant que des unités sont actives', (
      tester,
    ) async {
      final (app, _) = await _open(tester, args: edit());
      await tapText(tester, 'Archiver l’emplacement');
      expect(
        find.text('Archivez d’abord les 2 unités actives de ce site'),
        findsOneWidget,
      );
      expect(writesOf(app), isEmpty);
    });

    testWidgets('archiver sans unité active : confirmation puis requête', (
      tester,
    ) async {
      final server = PropertiesApi();
      server.script['GET /properties/$propertyVilla'] = [
        _detailWithUnits(propertyVilla, 0),
        _detailWithUnits(propertyVilla, 0),
      ];
      final (app, _) = await _open(
        tester,
        args: edit(propertyVilla),
        server: server,
      );
      await tapText(tester, 'Archiver l’emplacement');
      expect(find.text('Archiver l’emplacement ?'), findsOneWidget);
      await tester.tap(find.text('Archiver'));
      await tester.pumpAndSettle();
      final write = writesOf(app).single;
      expect(write.method, 'POST');
      expect(write.path, endsWith('/properties/$propertyVilla/archive'));
      expect(find.text('Emplacement archivé'), findsOneWidget);
    });

    testWidgets('emplacement archivé : restauration', (tester) async {
      final (app, _) = await _open(tester, args: edit(propertyArchived));
      await tapText(tester, 'Restaurer l’emplacement');
      await tester.tap(find.text('Restaurer'));
      await tester.pumpAndSettle();
      final write = writesOf(app).single;
      expect(write.method, 'DELETE');
      expect(write.path, endsWith('/properties/$propertyArchived/archive'));
      expect(find.text('Emplacement restauré'), findsOneWidget);
    });

    testWidgets('fiche en panne : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /properties/$propertyRoy'] = [networkFailure()];
      await _open(tester, args: edit(), server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Résidence Roy'), findsOneWidget);
    });
  });

  group('73 et 74 · mises en page', () {
    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      for (final args in [
        const PlaceFormArgs(defaultCountry: 'FR'),
        const PlaceFormArgs(placeId: propertyRoy),
      ]) {
        testWidgets(
          'aucun débordement à $width px, texte ×$scale (${args.placeId == null ? 'création' : 'modification'})',
          (tester) async {
            await _open(
              tester,
              args: args,
              size: Size(width, 2600),
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
