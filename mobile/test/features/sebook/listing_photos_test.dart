import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/review_fixtures.dart';

FakeHandler _handler({int photos = 3}) {
  return (call) {
    if (call.path == '/marketplace/listings/k3m7q9x2v8nb') {
      return {
        'data': {
          ...Fixtures.listingDetail(),
          'photos': [for (var i = 1; i <= photos; i++) ReviewFixtures.photo(i)],
        },
      };
    }
    if (call.path == '/marketplace/favorites') return Fixtures.page([]);
    if (call.path.endsWith('/reviews')) {
      return ReviewFixtures.page([], average: null, count: 0);
    }
    return null;
  };
}

void main() {
  const location = '/annonces/k3m7q9x2v8nb';

  testWidgets('fiche : compteur de photos, toucher ouvre la visionneuse', (
    tester,
  ) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ouvrir la photo 1 sur 3'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.listingPhotos);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(find.byTooltip('Fermer la visionneuse'), findsOneWidget);
    expect(find.text('Studio lumineux, Presqu’île'), findsOneWidget);
    expect(find.textContaining('Lyon · Presqu’île · 74'), findsOneWidget);
    expect(find.text('J’aime'), findsOneWidget);
    expect(find.text('Voir les détails'), findsOneWidget);
    expect(find.text('Partager'), findsOneWidget);
  });

  testWidgets('fiche : bande de miniatures, choisir change la photo de tête', (
    tester,
  ) async {
    final app = await pumpApp(tester, handler: _handler(), location: location);
    for (final n in [1, 2, 3]) {
      expect(find.bySemanticsLabel('Photo $n'), findsOneWidget);
    }
    await tester.tap(find.bySemanticsLabel('Photo 3'));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ouvrir la photo 3 sur 3'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.listingPhotos);
    expect(find.text('3 / 3'), findsOneWidget);
  });

  testWidgets('fiche : une seule photo, pas de bande de miniatures', (
    tester,
  ) async {
    await pumpApp(tester, handler: _handler(photos: 1), location: location);
    expect(find.bySemanticsLabel('Photo 1'), findsNothing);
    expect(find.text('1 / 1'), findsOneWidget);
  });

  testWidgets('visionneuse : balayage, zoom, détails et partage', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpApp(tester, handler: _handler(), location: location);
    await tester.tap(find.bySemanticsLabel('Ouvrir la photo 1 sur 3'));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(PageView).last, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Zoom'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Réduire'), findsOneWidget);
    await tester.tap(find.byTooltip('Réduire'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Zoom'), findsOneWidget);

    await tester.tap(find.text('Partager'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(copied, endsWith('/listings/k3m7q9x2v8nb'));
    expect(find.text('Lien de l’annonce copié'), findsOneWidget);

    await tester.tap(find.text('Voir les détails'));
    await tester.pumpAndSettle();
    expect(find.text('Détails'), findsOneWidget);
    expect(find.text('2 / 3'), findsNothing);
  });

  testWidgets('visionneuse : J’aime déconnecté mène à la connexion', (
    tester,
  ) async {
    final app = await pumpApp(
      tester,
      handler: _handler(),
      location: location,
      signedIn: false,
    );
    await tester.tap(find.bySemanticsLabel('Ouvrir la photo 1 sur 3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('J’aime'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.login);
  });

  testWidgets('fiche sans photo : vignette, pas de compteur', (tester) async {
    await pumpApp(tester, handler: _handler(photos: 0), location: location);
    expect(find.textContaining(' / '), findsNothing);
    expect(find.text('Studio lumineux, Presqu’île'), findsOneWidget);
  });

  testWidgets('visionneuse à 320 px, texte à 200 % : aucun débordement', (
    tester,
  ) async {
    await pumpApp(
      tester,
      handler: _handler(),
      location: location,
      size: const Size(320, 640),
      textScale: 2,
    );
    await tester.tap(find.bySemanticsLabel('Ouvrir la photo 1 sur 3'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
