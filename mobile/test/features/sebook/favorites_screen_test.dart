import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const _tall = Size(390, 1800);
const _studio = 'k3m7q9x2v8nb';
const _loft = 't4w6y8z2c5hd';

Map<String, Object?> _favorite(String ref, String title, String kind) => {
  ...Fixtures.listing(ref: ref, title: title, kind: kind),
  'favorited_at': '2026-12-01T10:00:00+00:00',
};

FakeHandler _handler({
  List<Map<String, Object?>>? favorites,
  Object? Function(RecordedCall call)? onWrite,
  Object? Function(RecordedCall call)? onList,
}) {
  return (call) {
    if (call.path == '/marketplace/favorites') {
      return onList?.call(call) ??
          Fixtures.page(
            favorites ??
                [
                  _favorite(
                    _studio,
                    'Studio lumineux, Presqu’île',
                    'short_stay',
                  ),
                  _favorite(_loft, 'Loft vue Saône', 'long_term'),
                ],
          );
    }
    if (call.path.startsWith('/marketplace/favorites/')) {
      return onWrite?.call(call) ?? <String, Object?>{};
    }
    return null;
  };
}

List<RecordedCall> _writes(Harness app) => app.api.calls
    .where((c) => c.path.startsWith('/marketplace/favorites/'))
    .toList();

void main() {
  testWidgets('bandeau, segments et cartes des biens sauvegardés', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.favorites,
      size: _tall,
    );
    expect(find.text('Mes favoris'), findsOneWidget);
    expect(find.text('2 biens sauvegardés'), findsOneWidget);
    expect(find.text('Tous'), findsOneWidget);
    expect(find.text('Studio lumineux, Presqu’île'), findsOneWidget);
    expect(find.text('Loft vue Saône'), findsOneWidget);
    expect(find.text('Courte durée'), findsWidgets);
    expect(
      find.byTooltip('Retirer Loft vue Saône des favoris'),
      findsOneWidget,
    );
  });

  testWidgets('le segment filtre sans changer le compte du bandeau', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.favorites,
      size: _tall,
    );
    await tester.tap(find.bySemanticsLabel('Longue durée'));
    await tester.pumpAndSettle();
    expect(find.text('Loft vue Saône'), findsOneWidget);
    expect(find.text('Studio lumineux, Presqu’île'), findsNothing);
    expect(find.text('2 biens sauvegardés'), findsOneWidget);
  });

  testWidgets('catégorie vide : message dédié', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(
        favorites: [_favorite(_studio, 'Studio lumineux', 'short_stay')],
      ),
      location: RouteName.favorites,
      size: _tall,
    );
    expect(find.text('1 bien sauvegardé'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Longue durée'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun favori dans cette catégorie'), findsOneWidget);
    expect(
      find.text('Changez de type d’annonce pour voir les autres biens.'),
      findsOneWidget,
    );
  });

  testWidgets('aucun favori : message et « Explorer les annonces »', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(favorites: []),
      location: RouteName.favorites,
      size: _tall,
    );
    expect(find.text('Aucun bien sauvegardé'), findsOneWidget);
    expect(find.text('Aucun favori pour le moment'), findsOneWidget);
    await tester.tap(find.text('Explorer les annonces'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.map);
  });

  testWidgets('retrait optimiste : toast, DELETE puis annulation par PUT', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.favorites,
      size: _tall,
    );
    await tester.tap(find.byTooltip('Retirer Loft vue Saône des favoris'));
    await tester.pump();
    expect(find.text('Loft vue Saône'), findsNothing);
    expect(find.text('1 bien sauvegardé'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Retiré des favoris'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
    expect(_writes(app).single.method, 'DELETE');
    expect(_writes(app).single.path, '/marketplace/favorites/$_loft');

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Loft vue Saône'), findsOneWidget);
    expect(find.text('2 biens sauvegardés'), findsOneWidget);
    expect(_writes(app).last.method, 'PUT');
    expect(_writes(app).last.path, '/marketplace/favorites/$_loft');
  });

  testWidgets('retrait refusé : le bien revient avec le message d’erreur', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(
        onWrite: (_) => problem(500, 'server_error', 'Service indisponible.'),
      ),
      location: RouteName.favorites,
      size: _tall,
    );
    await tester.tap(find.byTooltip('Retirer Loft vue Saône des favoris'));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(find.text('Loft vue Saône'), findsOneWidget);
    expect(find.text('Service indisponible.'), findsOneWidget);
  });

  testWidgets('chargement en échec : message et reprise', (tester) async {
    var failing = true;
    await pumpApp(
      tester,
      handler: _handler(
        onList: (_) => failing
            ? problem(500, 'server_error', 'Service indisponible.')
            : Fixtures.page([
                _favorite(_studio, 'Studio lumineux', 'short_stay'),
              ]),
      ),
      location: RouteName.favorites,
      size: _tall,
    );
    expect(find.text('Service indisponible.'), findsWidgets);
    failing = false;
    await tester.tap(find.text('Réessayer').first);
    await tester.pumpAndSettle();
    expect(find.text('Studio lumineux'), findsOneWidget);
  });

  testWidgets('déconnecté : invitation à se connecter', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.favorites,
      size: _tall,
      signedIn: false,
    );
    expect(find.text('Connexion requise'), findsOneWidget);
    expect(find.text('Se connecter'), findsWidgets);
  });

  testWidgets('toucher un bien ouvre sa fiche', (tester) async {
    final app = await pumpApp(
      tester,
      handler: (call) =>
          _handler()(call) ??
          (call.path == '/marketplace/listings/$_studio'
              ? {'data': Fixtures.listingDetail()}
              : null),
      location: RouteName.favorites,
      size: _tall,
    );
    await tester.tap(find.text('Studio lumineux, Presqu’île'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.listing);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: RouteName.favorites,
      size: const Size(320, 1800),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
