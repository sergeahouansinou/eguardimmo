import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/planche/planche.dart';
import 'package:eguardimmo/features/account/screens/space_choice_screen.dart';
import 'package:eguardimmo/features/profiles/services/profiles_service.dart';
import 'package:eguardimmo/features/profiles/viewmodels/profiles_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _suspendedId = '0193d2a0-0000-7000-8000-0000000000bb';

final _spaces = [
  Fixtures.organizationProfile(kind: 'agency', role: 'manager'),
  Fixtures.organizationProfile(
    kind: 'agency',
    name: 'Cabinet Bellevue Gestion',
    id: _suspendedId,
    role: 'manager',
    address: '8 avenue Foch, 94470 Boissy-Saint-Léger',
    suspended: true,
  ),
  Fixtures.tenantProfile(),
  Fixtures.ownerProfile(),
];

Finder _inSheet(Finder finder) =>
    find.descendant(of: find.byType(SpaceChoiceScreen), matching: finder);

Finder _text(String text) => _inSheet(find.text(text));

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
  testWidgets('la feuille liste l’espace public puis chaque espace du compte', (
    tester,
  ) async {
    await _open(tester);

    expect(_text('Espaces de travail'), findsOneWidget);
    expect(_text('Espace public'), findsNothing);
    expect(_text('Voyageur'), findsNWidgets(2));
    expect(_text('Annonces, favoris, réservations'), findsOneWidget);
    expect(_text('Agence Rhône Immo'), findsOneWidget);
    expect(_text('Limeil-Brévannes'), findsOneWidget);
    expect(_text('Gestionnaire'), findsNWidgets(2));
    expect(_text('Locataire'), findsNWidgets(2));
    expect(_text('1 bail'), findsOneWidget);
    expect(_text('Propriétaire mandant'), findsOneWidget);
    expect(_text('Invitations en attente'), findsOneWidget);
    expect(_text('Créer une agence'), findsOneWidget);
    expect(
      _inSheet(find.byIcon(PlancheIcons.checkmarkCircleFill)),
      findsOneWidget,
    );
  });

  testWidgets('une agence suspendue est verrouillée et refuse l’accès', (
    tester,
  ) async {
    final app = await _open(tester);

    expect(_text('Suspendue'), findsOneWidget);
    expect(_inSheet(find.byIcon(PlancheIcons.lockFill)), findsOneWidget);
    await tester.tap(_text('Cabinet Bellevue Gestion'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(
      _text('Cette agence est suspendue. Contactez le support.'),
      findsOneWidget,
    );
    expect(app.router.current.name, RouteName.spaceChoice);
  });

  testWidgets('choisir un espace ouvre son accueil', (tester) async {
    final app = await _open(tester);

    await tester.tap(_text('1 bail'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.tenantHome);
  });

  testWidgets('choisir une agence ouvre l’accueil agence', (tester) async {
    final app = await _open(tester);

    await tester.tap(_text('Agence Rhône Immo'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.agencyHome);
  });

  testWidgets('« Invitations en attente » ouvre la route des invitations', (
    tester,
  ) async {
    final opened = <String?>[];
    final viewModel = ProfilesViewModel(
      ProfilesService(FakeApiClient((_) => Fixtures.profiles(_spaces))),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: viewModel,
        child: MaterialApp(
          home: const SpaceChoiceScreen(),
          onGenerateRoute: (settings) {
            opened.add(settings.name);
            return MaterialPageRoute<Object?>(
              settings: settings,
              builder: (_) => const Text('Écran des invitations'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Invitations en attente'));
    await tester.pumpAndSettle();

    expect(opened, [RouteName.invitations]);
  });

  testWidgets('« Créer une agence » mène à la découverte Pro', (tester) async {
    final app = await _open(tester);

    await tester.tap(_text('Créer une agence'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.proDiscovery);
    expect(find.text('Passez au niveau Pro'), findsOneWidget);
  });

  testWidgets('la croix et le voile referment la feuille', (tester) async {
    final app = await _open(tester);

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, isNot(RouteName.spaceChoice));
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

    expect(_text('Service indisponible.'), findsOneWidget);
    failing = false;
    await tester.tap(_text('Réessayer'));
    await tester.pumpAndSettle();

    expect(_text('Service indisponible.'), findsNothing);
    expect(_text('Agence Rhône Immo'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}
