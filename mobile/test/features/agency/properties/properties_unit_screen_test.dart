import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/agency/properties/models/drafts.dart';
import 'package:eguardimmo/features/agency/properties/models/unit_photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

void main() {
  group('fiche lot et photos', () {
    Future<Harness> openUnit(
      WidgetTester tester, {
      PhotoPicker? picker,
      PropertiesApi? server,
      Size size = const Size(390, 3200),
      double textScale = 1,
    }) async {
      final (app, _) = await openProperties(
        tester,
        route: RouteName.agencyUnit,
        arguments: const ResourceArgs(unitA1, tab: 1),
        picker: picker,
        server: server,
        size: size,
        textScale: textScale,
      );
      return app;
    }

    testWidgets('photos : grille, compteur et zone d’ajout', (tester) async {
      await openUnit(tester);
      expect(find.text('2 sur 12 photos'), findsOneWidget);
      expect(find.text('Couverture'), findsOneWidget);
      expect(find.text('Ajouter une photo'), findsOneWidget);
    });

    testWidgets('photo trop lourde : refus listé, aucune requête', (
      tester,
    ) async {
      final big = Uint8List(UnitPhoto.maxBytes + 1)..setAll(0, pngHeader());
      final app = await openUnit(
        tester,
        picker: FakePhotoPicker((bytes: big, name: 'gros.png')),
      );
      await tapText(tester, 'Galerie');
      expect(find.text('gros.png'), findsOneWidget);
      expect(find.textContaining('8 Mo au maximum'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('fichier non image : refus du format', (tester) async {
      final app = await openUnit(
        tester,
        picker: FakePhotoPicker((
          bytes: Uint8List.fromList('texte'.codeUnits),
          name: 'note.png',
        )),
      );
      await tapText(tester, 'Galerie');
      expect(find.textContaining('JPEG, PNG et WebP'), findsWidgets);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('photo valide : une requête d’envoi', (tester) async {
      final app = await openUnit(
        tester,
        picker: FakePhotoPicker((bytes: pngHeader(), name: 'salon.png')),
      );
      await tapText(tester, 'Prendre une photo');
      final post = writesOf(app).single;
      expect(post.method, 'POST');
      expect(post.path, endsWith('/units/$unitA1/photos'));
    });

    testWidgets('rôle comptable : photos en lecture seule', (tester) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await openUnit(tester, server: server);
      expect(find.text('Ajouter une photo'), findsNothing);
      expect(find.byTooltip('Modifier'), findsNothing);
      expect(find.text('2 sur 12 photos'), findsOneWidget);
    });

    testWidgets('annexes : l’annexe du lot est listée', (tester) async {
      await openProperties(
        tester,
        route: RouteName.agencyUnit,
        arguments: const ResourceArgs(unitA1, tab: 3),
      );
      expect(find.text('P-1'), findsOneWidget);
      expect(find.byTooltip('Ajouter une annexe'), findsOneWidget);
    });

    testWidgets('archivage d’un lot loué : avertissement avant confirmation', (
      tester,
    ) async {
      await openProperties(
        tester,
        route: RouteName.agencyUnit,
        arguments: const ResourceArgs(unitA1),
      );
      await tapText(tester, 'Archiver ce lot');
      expect(find.textContaining('actuellement loué'), findsOneWidget);
    });
  });

  group('320 px et texte agrandi', () {
    for (final (name, route, arguments) in <(String, String, Object?)>[
      ('accueil', RouteName.agencyPropertiesHome, null),
      ('fiche bien', RouteName.agencyProperty, const ResourceArgs(propertyRoy)),
      ('fiche lot', RouteName.agencyUnit, const ResourceArgs(unitA1)),
      (
        'photos du lot',
        RouteName.agencyUnit,
        const ResourceArgs(unitA1, tab: 1),
      ),
      (
        'formulaire bien',
        RouteName.agencyPropertyForm,
        const PropertyFormArgs(propertyId: propertyRoy),
      ),
      (
        'formulaire lot',
        RouteName.agencyUnitForm,
        const UnitFormArgs(unitId: unitA1),
      ),
    ]) {
      testWidgets('$name : aucun débordement', (tester) async {
        await openProperties(
          tester,
          route: route,
          arguments: arguments,
          size: const Size(320, 640),
          textScale: 1.6,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
