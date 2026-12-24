import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/places/models/place_draft.dart';
import 'package:eguardimmo/features/agency/places/widgets/place_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/harness.dart';
import '../properties/properties_api.dart';
import '../properties/properties_harness.dart';

Future<(Harness, PropertiesApi)> _open(
  WidgetTester tester, {
  String route = RouteName.agencyPlaceMap,
  Object? arguments,
  Size size = const Size(390, 1400),
  double textScale = 1,
}) => openProperties(
  tester,
  route: route,
  arguments:
      arguments ??
      const PlaceAddressArgs(PlaceDraft(name: 'Résidence Test', country: 'FR')),
  size: size,
  textScale: textScale,
);

Finder _input(int index) => find.byType(TextField).at(index);

String _text(WidgetTester tester, int index) =>
    tester.widget<TextField>(_input(index)).controller!.text;

void _clipboard(String text) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.getData') {
          return <String, Object?>{'text': text};
        }
        return null;
      });
  addTearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );
}

void main() {
  group('75 · adresse sur la carte', () {
    testWidgets('affiche la carte, la recherche et l’adresse choisie', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Adresse sur la carte'), findsOneWidget);
      expect(find.text('Saisir'), findsOneWidget);
      expect(find.text('Recherchez l’adresse ici'), findsOneWidget);
      expect(find.text('Adresse choisie'), findsOneWidget);
      expect(find.text('Résidence Test'), findsOneWidget);
      expect(find.text('France (FR)'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(3));
      expect(find.text('Utiliser cette adresse'), findsOneWidget);
      expect(find.bySemanticsLabel('Ma position'), findsOneWidget);
    });

    testWidgets('toucher la carte déplace le repère', (tester) async {
      await _open(tester);
      final before = tester.getTopLeft(find.byType(PlacePin));
      await tester.tapAt(const Offset(60, 200));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(PlacePin)), isNot(before));
    });

    testWidgets('une suggestion connue renseigne ville, code postal, pays', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField).first, 'lyo');
      await tester.pumpAndSettle();
      expect(find.text('69003'), findsOneWidget);
      await tester.tap(find.text('69003'));
      await tester.pumpAndSettle();
      expect(find.text('Lyon'), findsOneWidget);
      expect(find.text('69003'), findsOneWidget);
      expect(find.text('Aucune suggestion'), findsNothing);
    });

    testWidgets('sans suggestion : lien vers la saisie manuelle', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField).first, 'zzzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucune suggestion'), findsOneWidget);
      await tester.tap(find.text('Saisir l’adresse manuellement'));
      await tester.pumpAndSettle();
      expect(find.text('Saisir l’adresse'), findsOneWidget);
    });

    testWidgets('fermer la feuille puis la rouvrir', (tester) async {
      await _open(tester);
      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Adresse choisie'), findsNothing);
      await tester.tap(find.text('Voir l’adresse choisie'));
      await tester.pumpAndSettle();
      expect(find.text('Adresse choisie'), findsOneWidget);
    });

    testWidgets('Ma position sans service : message explicite', (tester) async {
      await _open(tester);
      await tester.tap(find.bySemanticsLabel('Ma position'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Position indisponible'), findsOneWidget);
    });

    testWidgets('nom vide : refus, puis retour au formulaire rempli', (
      tester,
    ) async {
      await _open(
        tester,
        route: RouteName.agencyPlaceForm,
        arguments: const PlaceFormArgs(defaultCountry: 'FR'),
      );
      await tester.tap(find.text('Piquer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Utiliser cette adresse'));
      await tester.pumpAndSettle();
      expect(find.text('Ce champ est requis'), findsOneWidget);
      await tester.enterText(_input(1), 'Résidence Lilas');
      await tester.enterText(find.byType(TextField).first, 'lyo');
      await tester.pumpAndSettle();
      await tester.tap(find.text('69003'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Utiliser cette adresse'));
      await tester.pumpAndSettle();
      expect(find.text('Localisation'), findsOneWidget);
      expect(find.text('Adresse choisie sur la carte.'), findsOneWidget);
      expect(_text(tester, 0), 'Résidence Lilas');
      expect(_text(tester, 3), '69003');
      expect(_text(tester, 4), 'Lyon');
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        await _open(tester, size: Size(width, 900), textScale: scale);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('208 · adresse manuelle', () {
    const args = PlaceAddressArgs(PlaceDraft(country: 'FR'));

    testWidgets('affiche la barre de remplissage sans position', (
      tester,
    ) async {
      await _open(
        tester,
        route: RouteName.agencyPlaceManualAddress,
        arguments: args,
      );
      expect(find.text('Saisir l’adresse'), findsOneWidget);
      expect(find.text('Carte'), findsOneWidget);
      expect(find.text('Coller'), findsOneWidget);
      expect(find.text('Dicter'), findsOneWidget);
      expect(find.text('Ma position'), findsNothing);
      expect(find.text('Type de site'), findsNothing);
      expect(
        find.textContaining('La recherche ou la carte ne répond pas'),
        findsOneWidget,
      );
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Utiliser cette adresse'), findsOneWidget);
    });

    testWidgets('valeurs manquantes : message sur chaque champ', (
      tester,
    ) async {
      await _open(
        tester,
        route: RouteName.agencyPlaceManualAddress,
        arguments: args,
      );
      await tester.tap(find.text('Utiliser cette adresse'));
      await tester.pumpAndSettle();
      expect(find.text('Ce champ est requis'), findsNWidgets(4));
    });

    testWidgets('Coller remplit les champs', (tester) async {
      _clipboard('7 rue Émile Zola, 94450 Limeil-Brévannes');
      await _open(
        tester,
        route: RouteName.agencyPlaceManualAddress,
        arguments: args,
      );
      await tester.tap(find.text('Coller'));
      await tester.pumpAndSettle();
      expect(_text(tester, 1), '7 rue Émile Zola');
      expect(_text(tester, 3), '94450');
      expect(_text(tester, 4), 'Limeil-Brévannes');
      expect(find.text('Adresse découpée automatiquement.'), findsOneWidget);
    });

    testWidgets('Carte ouvre la carte avec l’adresse en cours', (tester) async {
      await _open(
        tester,
        route: RouteName.agencyPlaceManualAddress,
        arguments: args,
      );
      await tester.tap(find.text('Carte'));
      await tester.pumpAndSettle();
      expect(find.text('Adresse sur la carte'), findsOneWidget);
    });

    testWidgets('carte → saisie → adresse reprise dans le formulaire', (
      tester,
    ) async {
      await _open(
        tester,
        route: RouteName.agencyPlaceForm,
        arguments: const PlaceFormArgs(defaultCountry: 'FR'),
      );
      await tester.tap(find.text('Piquer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saisir'));
      await tester.pumpAndSettle();
      await tester.enterText(_input(0), 'Résidence Zola');
      await tester.enterText(_input(1), '7 rue Émile Zola');
      await tester.enterText(_input(3), '94450');
      await tester.enterText(_input(4), 'Limeil-Brévannes');
      await tester.pumpAndSettle();
      expect(find.text('champs requis'), findsNothing);
      await tester.tap(find.text('Utiliser cette adresse'));
      await tester.pumpAndSettle();
      expect(find.text('Localisation'), findsOneWidget);
      expect(_text(tester, 0), 'Résidence Zola');
      expect(_text(tester, 1), '7 rue Émile Zola');
      expect(_text(tester, 4), 'Limeil-Brévannes');
    });

    for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
      testWidgets('aucun débordement à $width px, texte ×$scale', (
        tester,
      ) async {
        await _open(
          tester,
          route: RouteName.agencyPlaceManualAddress,
          arguments: args,
          size: Size(width, 2400),
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
