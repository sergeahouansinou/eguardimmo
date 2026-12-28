import 'package:eguardimmo/features/sebook/widgets/home/listing_cover.dart';
import 'package:eguardimmo/features/sebook/widgets/home/listing_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const _cover = 'https://api.example.test/photos/couverture';

Finder _covers() => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is NetworkImage &&
      (widget.image as NetworkImage).url == _cover,
);

void main() {
  Future<void> accueil(WidgetTester tester, String? cover) => pumpApp(
    tester,
    size: const Size(390, 3000),
    handler: (call) => switch (call.path) {
      '/marketplace/listings' => Fixtures.listingsPage([
        Fixtures.listing(extra: {'cover_url': cover}),
      ]),
      '/marketplace/favorites' => Fixtures.page([]),
      _ => null,
    },
  );

  testWidgets('accueil : la couverture de l’API s’affiche à la une et dans le '
      'fil', (tester) async {
    await accueil(tester, _cover);
    expect(_covers(), findsNWidgets(2));
  });

  testWidgets('accueil : sans couverture, vignette sans photo', (tester) async {
    await accueil(tester, null);
    expect(_covers(), findsNothing);
    expect(find.byType(ListingPlaceholder), findsWidgets);
  });

  testWidgets('photo illisible : vignette sans photo, sans exception', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ListingCover(url: _cover, radius: 8)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListingPlaceholder), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
