import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/agency/properties/models/lot_args.dart';
import 'package:eguardimmo/features/agency/properties/models/unit_photo.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'lot_overflow.dart';
import 'properties_api.dart';
import 'properties_harness.dart';

void main() {
  group('64 · galerie du bien', () {
    Future<(Harness, PropertiesApi)> open(
      WidgetTester tester, {
      String property = propertyRoy,
      PropertiesApi? server,
    }) => openProperties(
      tester,
      route: RouteName.agencyPropertyGallery,
      arguments: ResourceArgs(property),
      server: server,
    );

    testWidgets('photos du bien : compteur, principale et rang', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Galerie'), findsOneWidget);
      expect(find.text('2 photos'), findsOneWidget);
      expect(find.text('Photo principale'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.text('2 / 2'), findsOneWidget);
    });

    testWidgets('visionneuse : navigation circulaire et principale', (
      tester,
    ) async {
      final (app, _) = await open(tester);
      await tester.tap(find.bySemanticsLabel('Agrandir la photo 1'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Photo en plein écran'), findsOneWidget);
      expect(find.text('Photo principale'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Photo précédente'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('Définir comme photo principale'), findsOneWidget);
      await tester.tap(find.text('Définir comme photo principale'));
      await tester.pumpAndSettle();
      final patch = writesOf(app).single;
      expect(patch.method, 'PATCH');
      expect(patch.path, endsWith('/units/$unitA1/photos/$photo2'));
      expect(bodyOf(patch), {'is_cover': true});
      expect(find.text('Photo principale mise à jour'), findsOneWidget);
    });

    testWidgets('fermer la visionneuse revient à la galerie', (tester) async {
      await open(tester);
      await tester.tap(find.bySemanticsLabel('Agrandir la photo 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Galerie'), findsOneWidget);
    });

    testWidgets('bien sans photo : état vide', (tester) async {
      await open(tester, property: propertyVilla);
      expect(find.text('Aucune photo pour ce bien'), findsOneWidget);
    });

    testWidgets('panne réseau : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /units'] = [
        propertiesFixture('units'),
        networkFailure(),
      ];
      await open(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('2 photos'), findsOneWidget);
    });

    testWidgets('rôle comptable : aucune action de modification', (
      tester,
    ) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await open(tester, server: server);
      await tester.tap(find.bySemanticsLabel('Agrandir la photo 1'));
      await tester.pumpAndSettle();
      expect(find.text('Photo principale'), findsNothing);
      expect(find.text('Définir comme photo principale'), findsNothing);
    });

    testWidgets('320 et 375 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        route: RouteName.agencyPropertyGallery,
        arguments: const ResourceArgs(propertyRoy),
      );
    });
  });

  group('67 · photos du lot', () {
    Future<(Harness, PropertiesApi)> open(
      WidgetTester tester, {
      String unit = unitA1,
      PropertiesApi? server,
      PhotoPicker? picker,
    }) => openProperties(
      tester,
      route: RouteName.agencyUnitImages,
      arguments: UnitImagesArgs(unit, reference: 'A-1'),
      server: server,
      picker: picker,
    );

    testWidgets('grille : titre, compteur, rangs et suppression', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Photos'), findsOneWidget);
      expect(find.text('2 photos'), findsOneWidget);
      expect(find.text('Photos · A-1'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('2/2'), findsOneWidget);
      expect(find.bySemanticsLabel('Supprimer la photo 1'), findsOneWidget);
      expect(find.byTooltip('Ajouter des photos'), findsOneWidget);
    });

    testWidgets('suppression : confirmation puis requête DELETE', (
      tester,
    ) async {
      final (app, _) = await open(tester);
      await tester.tap(find.bySemanticsLabel('Supprimer la photo 2'));
      await tester.pumpAndSettle();
      expect(
        find.text('Supprimer cette photo ? Cette action est irréversible.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Non'));
      await tester.pumpAndSettle();
      expect(writesOf(app), isEmpty);
      await tester.tap(find.bySemanticsLabel('Supprimer la photo 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oui, supprimer'));
      await tester.pumpAndSettle();
      final call = writesOf(app).single;
      expect(call.method, 'DELETE');
      expect(call.path, endsWith('/units/$unitA1/photos/$photo2'));
      expect(find.text('Photo supprimée'), findsOneWidget);
    });

    testWidgets('ajout : source puis envoi de la photo', (tester) async {
      final (app, _) = await open(
        tester,
        picker: FakePhotoPicker((bytes: pngHeader(), name: 'salon.png')),
      );
      await tester.tap(find.byTooltip('Ajouter des photos'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Prendre une photo');
      final post = writesOf(app).single;
      expect(post.method, 'POST');
      expect(post.path, endsWith('/units/$unitA1/photos'));
      expect(find.text('1 photo ajoutée'), findsOneWidget);
    });

    testWidgets('photo trop lourde : refus et aucune requête', (tester) async {
      final big = Uint8List(UnitPhoto.maxBytes + 1)..setAll(0, pngHeader());
      final (app, _) = await open(
        tester,
        picker: FakePhotoPicker((bytes: big, name: 'gros.png')),
      );
      await tester.tap(find.byTooltip('Ajouter des photos'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Choisir dans la galerie');
      expect(find.textContaining('8 Mo au maximum'), findsWidgets);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(writesOf(app), isEmpty);
    });

    testWidgets('lot sans photo : état vide et ajout', (tester) async {
      await open(tester, unit: unitA2);
      expect(find.text('Aucune photo pour cette unité'), findsOneWidget);
      expect(find.text('Ajouter des photos'), findsOneWidget);
    });

    testWidgets('visionneuse : navigation sans pied d’action', (tester) async {
      await open(tester);
      await tester.tap(find.bySemanticsLabel('Agrandir la photo 1'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Photo suivante'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.text('Définir comme photo principale'), findsNothing);
    });

    testWidgets('panne réseau : message et reprise', (tester) async {
      final server = PropertiesApi();
      server.script['GET /units/$unitA1/photos'] = [networkFailure()];
      await open(tester, server: server);
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('2 photos'), findsOneWidget);
    });

    testWidgets('rôle comptable : lecture seule', (tester) async {
      final server = PropertiesApi()..roles = 'agency/roles_accountant';
      await open(tester, server: server);
      expect(find.byTooltip('Ajouter des photos'), findsNothing);
      expect(find.bySemanticsLabel('Supprimer la photo 1'), findsNothing);
      expect(find.text('2 photos'), findsOneWidget);
    });

    testWidgets('320 et 375 px, texte ×2 : aucun débordement', (tester) async {
      await expectNoOverflow(
        tester,
        route: RouteName.agencyUnitImages,
        arguments: const UnitImagesArgs(unitA1, reference: 'A-1'),
      );
    });
  });
}
