import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

final _spaces = [
  Fixtures.organizationProfile(kind: 'agency'),
  Fixtures.tenantProfile(),
];

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler? handler,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: handler ?? tenantApi,
  location: RouteName.spaceChoice,
  profiles: _spaces,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('liste tous les espaces, le voyageur est actif par défaut', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Choisir un espace'), findsOneWidget);
    expect(find.text('Voyageur'), findsOneWidget);
    expect(find.text('Rechercher et réserver'), findsOneWidget);
    expect(find.text('Agence Rhône Immo'), findsOneWidget);
    expect(find.text('Espace professionnel · Titulaire'), findsOneWidget);
    expect(find.text('Locataire'), findsOneWidget);
    expect(find.text('1 bail'), findsOneWidget);
    expect(find.byIcon(PlancheIcons.checkmark), findsOneWidget);
  });

  testWidgets('choisir un espace ouvre son accueil', (tester) async {
    final app = await _open(tester);

    await tester.tap(find.text('Locataire'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.tenantHome);
  });

  testWidgets('un échec de chargement propose de réessayer', (tester) async {
    var failing = true;
    await _open(
      tester,
      handler: (call) {
        if (call.path == '/me/profiles' && failing) {
          return problem(500, 'server_error', 'Service indisponible.');
        }
        if (call.path == '/me/profiles') return Fixtures.profiles(_spaces);
        return tenantApi(call);
      },
    );

    expect(find.text('Service indisponible.'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Service indisponible.'), findsNothing);
    expect(find.text('Agence Rhône Immo'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}
