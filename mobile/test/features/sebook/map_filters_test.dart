import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/sebook/widgets/map/map_pin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/map_fixtures.dart';

Object? _market(RecordedCall call) {
  if (call.path == '/marketplace/listings/map') {
    final longTerm = call.query?['kind'] == 'long_term';
    return longTerm
        ? MapFixtures.page([MapFixtures.pin()], total: 1)
        : MapFixtures.threePins();
  }
  if (call.path == '/marketplace/favorites') return Fixtures.page([]);
  return null;
}

Future<Harness> _open(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final app = await pumpApp(
    tester,
    handler: _market,
    location: RouteName.map,
    size: size,
    textScale: textScale,
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> _openSheet(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Filtres'));
  await tester.pumpAndSettle();
}

Finder _apply(Pattern label) => find.bySemanticsLabel(label);

void main() {
  testWidgets('la feuille reprend le contenu de la planche', (tester) async {
    await _open(tester);
    await _openSheet(tester);

    for (final text in [
      'Filtrer les annonces',
      'Réinitialiser',
      'Type d’annonce',
      'Longue durée',
      'Courte durée',
      'Type de bien',
      'Fourchette de prix (€)',
      'Par mois en longue durée, par nuit en courte durée.',
      'Équipements',
      'Voyageurs minimum',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(_apply('Appliquer les filtres · 3 biens'), findsOneWidget);
    expect(find.byTooltip('Filtres'), findsOneWidget);
  });

  testWidgets(
    'choisir « Longue durée » met le compteur à jour (zone visible)',
    (tester) async {
      final app = await _open(tester);
      await _openSheet(tester);

      await tester.tap(find.text('Longue durée'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(_apply('Appliquer les filtres · 1 bien'), findsOneWidget);
      final count = app.api.calls
          .where((c) => c.path == '/marketplace/listings/map')
          .last;
      expect(count.query!['kind'], 'long_term');
      expect(count.query!.containsKey('south'), isTrue);
    },
  );

  testWidgets('appliquer relance la recherche, affiche le toast et le badge', (
    tester,
  ) async {
    final app = await _open(tester);
    await _openSheet(tester);
    await tester.tap(find.text('Longue durée'));
    await tester.tap(find.text('Wi-Fi'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(_apply('Appliquer les filtres · 1 bien'));
    await tester.pumpAndSettle();

    expect(find.text('2 filtres appliqués'), findsOneWidget);
    final last = app.api.calls
        .where((c) => c.path == '/marketplace/listings/map')
        .last;
    expect(last.query!['kind'], 'long_term');
    expect(last.query!['amenities[]'], ['wifi']);
    expect(find.byType(MapPinView), findsNWidgets(1));
    expect(find.text('1 bien dans la zone'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtres, 2 filtres actifs'), findsOneWidget);
  });

  testWidgets('réinitialiser puis appliquer : aucun filtre actif', (
    tester,
  ) async {
    await _open(tester);
    await _openSheet(tester);
    await tester.tap(find.text('Longue durée'));
    await tester.pumpAndSettle();
    await tester.tap(_apply(RegExp('^Appliquer les filtres')));
    await tester.pumpAndSettle();
    expect(find.text('1 filtre appliqué'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await _openSheet(tester);
    await tester.tap(find.text('Réinitialiser'));
    await tester.pumpAndSettle();
    await tester.tap(_apply(RegExp('^Appliquer les filtres')));
    await tester.pumpAndSettle();

    expect(find.text('Aucun filtre actif'), findsOneWidget);
    expect(find.bySemanticsLabel('Filtres'), findsOneWidget);
  });

  testWidgets('prix minimum ≥ maximum : message et application sans effet', (
    tester,
  ) async {
    final app = await _open(tester);
    await _openSheet(tester);
    final before = app.api.calls.length;

    await tester.enterText(find.bySemanticsLabel('Prix minimum'), '900');
    await tester.enterText(find.bySemanticsLabel('Prix maximum'), '500');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(
      find.text('Le prix minimum doit être inférieur au prix maximum.'),
      findsOneWidget,
    );
    expect(app.api.calls.length, before);

    await tester.tap(_apply(RegExp('^Appliquer les filtres')));
    await tester.pumpAndSettle();
    expect(find.text('Filtrer les annonces'), findsOneWidget);

    await tester.enterText(find.bySemanticsLabel('Prix maximum'), '1500');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(
      find.text('Le prix minimum doit être inférieur au prix maximum.'),
      findsNothing,
    );
  });

  testWidgets('voyageurs : pas-à-pas borné à 1', (tester) async {
    final app = await _open(tester);
    await _openSheet(tester);
    await tester.tap(find.bySemanticsLabel('Plus de voyageurs'));
    await tester.tap(find.bySemanticsLabel('Plus de voyageurs'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('3'), findsOneWidget);
    expect(
      app.api.calls
          .where((c) => c.path == '/marketplace/listings/map')
          .last
          .query!['guests'],
      3,
    );

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.bySemanticsLabel('Moins de voyageurs'));
    }
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('fermer la feuille sans appliquer ne change rien', (
    tester,
  ) async {
    final app = await _open(tester);
    await _openSheet(tester);
    await tester.tap(find.text('Longue durée'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(195, 20));
    await tester.pumpAndSettle();

    expect(find.text('Filtrer les annonces'), findsNothing);
    expect(find.byType(MapPinView), findsNWidgets(3));
    expect(find.bySemanticsLabel('Filtres'), findsOneWidget);
    expect(app.api.calls, isNotEmpty);
  });

  for (final size in [const Size(375, 812), const Size(320, 568)]) {
    testWidgets('${size.width.toInt()} px, texte à 200 % : aucun débordement', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: 2);
      await _openSheet(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Filtrer les annonces'), findsOneWidget);
    });
  }
}
