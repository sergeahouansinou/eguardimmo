import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/sebook/services/device_locator.dart';
import 'package:eguardimmo/features/sebook/widgets/map/map_pin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/map_fakes.dart';
import '../../helpers/map_fixtures.dart';

const _limeil = 'Limeil-Brévannes, 94450 · Val-de-Marne · France';

FakeHandler _market({Object? Function(String q)? places}) =>
    (call) => switch (call.path) {
      '/marketplace/listings/map' => MapFixtures.threePins(),
      '/marketplace/favorites' => Fixtures.page([]),
      '/marketplace/places' => (places ?? _defaultPlaces)(
        '${call.query?['q'] ?? ''}',
      ),
      _ => null,
    };

Object? _defaultPlaces(String q) => q.toLowerCase().startsWith('zzz')
    ? Fixtures.places(const [])
    : Fixtures.places([
        MapFixtures.place(),
        MapFixtures.place(
          slug: 'limeil-sur-seine',
          name: 'Limeil-sur-Seine',
          postalCode: '77000',
          region: null,
          latitude: 48.6,
          longitude: 2.6,
        ),
      ]);

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler? handler,
  Size size = const Size(390, 844),
  double textScale = 1,
  DeviceLocator? locator,
}) async {
  final app = await pumpApp(
    tester,
    handler: handler ?? _market(),
    location: RouteName.map,
    size: size,
    textScale: textScale,
    deviceLocator: locator,
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.bySemanticsLabel('Rechercher une ville ou un code postal'),
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Iterable<RecordedCall> _calls(Harness app, String path) =>
    app.api.calls.where((c) => c.path == path);

void main() {
  testWidgets('état initial : consigne, « Autour de moi » et villes proches', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Autour de moi'), findsOneWidget);
    expect(find.text('Utiliser ma position'), findsOneWidget);
    expect(
      find.text(
        'Tapez une ville ou un code postal pour la localiser sur la carte.',
      ),
      findsOneWidget,
    );
    expect(find.text('Villes proches'), findsOneWidget);
    expect(find.text('Créteil'), findsOneWidget);
    expect(find.byTooltip('Retour à la carte'), findsOneWidget);
    expect(find.byTooltip('Effacer la recherche'), findsNothing);
  });

  testWidgets('un seul caractère : consigne de longueur minimale', (
    tester,
  ) async {
    final app = await _open(tester);
    await _type(tester, 'L');
    expect(
      find.text('Saisissez au moins 2 caractères pour localiser une ville.'),
      findsOneWidget,
    );
    expect(_calls(app, '/marketplace/places'), isEmpty);
  });

  testWidgets('résultats : sous-titre code postal · région · pays', (
    tester,
  ) async {
    await _open(tester);
    await _type(tester, 'Lim');

    expect(find.text('94450 · Val-de-Marne · France'), findsOneWidget);
    expect(find.text('77000 · France'), findsOneWidget);
    expect(find.bySemanticsLabel(_limeil), findsOneWidget);
  });

  testWidgets('le début saisi est en gras, le reste en normal', (tester) async {
    await _open(tester);
    await _type(tester, 'lim');

    final rich = tester
        .widgetList<RichText>(find.byType(RichText))
        .firstWhere((w) => w.text.toPlainText() == 'Limeil-Brévannes');
    final spans = ((rich.text as TextSpan).children!.single as TextSpan)
        .children!
        .cast<TextSpan>();
    expect(spans.first.text, 'Lim');
    expect(spans.first.style!.fontWeight, FontWeight.w700);
    expect(spans.last.text, 'eil-Brévannes');
    expect(spans.last.style!.fontWeight, FontWeight.w400);
  });

  testWidgets('choisir un lieu revient à la carte et la recentre', (
    tester,
  ) async {
    final app = await _open(tester);
    await _type(tester, 'Lim');
    final before = _calls(app, '/marketplace/listings/map').length;

    await tester.tap(find.bySemanticsLabel(_limeil));
    await tester.pumpAndSettle();

    expect(app.router.current, const AppLocation(RouteName.map));
    final calls = _calls(app, '/marketplace/listings/map').toList();
    expect(calls.length, before + 1);
    final north = double.parse('${calls.last.query!['north']}');
    final south = double.parse('${calls.last.query!['south']}');
    expect((north + south) / 2, closeTo(48.7432, 0.01));
    expect(find.text('3 biens dans la zone'), findsOneWidget);
  });

  testWidgets('aucun résultat : « Aucune suggestion »', (tester) async {
    await _open(tester);
    await _type(tester, 'zzzz');
    expect(find.text('Aucune suggestion'), findsOneWidget);
    expect(find.text('Essayez avec un autre terme.'), findsOneWidget);
  });

  testWidgets('erreur : message et « Réessayer » relance la recherche', (
    tester,
  ) async {
    var fail = true;
    final app = await _open(
      tester,
      handler: _market(
        places: (q) =>
            fail ? networkFailure() : Fixtures.places([MapFixtures.place()]),
      ),
    );
    await _type(tester, 'Lim');
    expect(find.text('Recherche impossible'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Recherche impossible'), findsNothing);
    expect(find.text('94450 · Val-de-Marne · France'), findsOneWidget);
    expect(_calls(app, '/marketplace/places'), hasLength(2));
  });

  testWidgets('une ville proche remplit le champ et lance la recherche', (
    tester,
  ) async {
    final app = await _open(tester);
    await tester.tap(find.text('Créteil'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Créteil'), findsOneWidget);
    expect(
      _calls(app, '/marketplace/places').last.query,
      containsPair('q', 'Créteil'),
    );
  });

  testWidgets('effacer vide le champ et revient à la consigne', (tester) async {
    await _open(tester);
    await _type(tester, 'Lim');
    await tester.tap(find.byTooltip('Effacer la recherche'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, ''), findsOneWidget);
    expect(
      find.text(
        'Tapez une ville ou un code postal pour la localiser sur la carte.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('« Autour de moi » localise et recentre la carte', (
    tester,
  ) async {
    final locator = FakeDeviceLocator(const LocationFound(48.8566, 2.3522));
    final app = await _open(tester, locator: locator);
    await tester.tap(find.text('Autour de moi'));
    await tester.pumpAndSettle();

    expect(app.router.current, const AppLocation(RouteName.map));
    expect(locator.calls, 1);
    expect(find.text('Carte centrée sur votre position'), findsOneWidget);
  });

  testWidgets('retour sans choix : la carte est inchangée', (tester) async {
    final app = await _open(tester);
    await tester.tap(find.byTooltip('Retour à la carte'));
    await tester.pumpAndSettle();
    expect(app.router.current, const AppLocation(RouteName.map));
    expect(find.byType(MapPinView), findsWidgets);
  });

  for (final size in [const Size(375, 812), const Size(320, 568)]) {
    testWidgets('${size.width.toInt()} px, texte à 200 % : aucun débordement', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: 2);
      await _type(tester, 'Lim');
      expect(tester.takeException(), isNull);
      expect(find.text('94450 · Val-de-Marne · France'), findsOneWidget);
    });
  }
}
