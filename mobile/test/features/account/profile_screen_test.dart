import 'package:eguardimmo/core/config/app_config.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/account/utils/account_dates.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

final _spaces = [
  Fixtures.organizationProfile(kind: 'agency'),
  Fixtures.ownerProfile(),
  Fixtures.tenantProfile(),
];

Object? _api(RecordedCall call) {
  switch ((call.method, call.path)) {
    case ('GET', '/me'):
      return apiFixture('account/me_with_history');
    case ('GET', '/marketplace/listings'):
      return Fixtures.listingsPage([Fixtures.listing()]);
    case ('GET', '/marketplace/favorites'):
      return Fixtures.page([]);
    case ('GET', '/privacy/requests'):
      return apiFixture('account/privacy_requests');
    case ('GET', '/me/security'):
      return apiFixture('account/security');
    case ('GET', '/me/sign-in-activity'):
      return apiFixture('account/sign_in_activity');
    case ('DELETE', '/auth/token'):
      return null;
  }
  return tenantApi(call);
}

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = _api,
  List<Map<String, Object?>>? profiles,
  bool signedIn = true,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: handler,
  location: RouteName.accountProfile,
  profiles: profiles ?? _spaces,
  signedIn: signedIn,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('affiche l’identité, les informations et les espaces du compte', (
    tester,
  ) async {
    await _open(tester);

    expect(find.text('Mon profil'), findsOneWidget);
    expect(find.text('Koffi Adjovi'), findsOneWidget);
    expect(find.text('KA'), findsOneWidget);
    expect(find.text('koffi.adjovi@exemple.fr'), findsNWidgets(2));
    expect(find.text('Vérifié'), findsOneWidget);
    expect(find.text('Dernière connexion'), findsOneWidget);
    expect(
      find.text(
        AccountDates.login(DateTime.parse('2026-11-22T08:14:00+00:00')),
      ),
      findsOneWidget,
    );
    expect(find.text('+33612345678'), findsOneWidget);
    expect(find.text('Connexion précédente'), findsOneWidget);
    expect(
      find.text(
        AccountDates.login(DateTime.parse('2026-11-20T19:02:00+00:00')),
      ),
      findsOneWidget,
    );

    expect(find.text('Agence Rhône Immo'), findsOneWidget);
    expect(find.text('Espace professionnel · Titulaire'), findsOneWidget);
    expect(find.text('Propriétaire mandant'), findsOneWidget);
    expect(find.text('2 mandats'), findsOneWidget);
    expect(find.text('Locataire'), findsOneWidget);
    expect(find.text('1 bail'), findsOneWidget);
    expect(find.text('Voyageur'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Supprimer mon compte'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Modifier'), findsOneWidget);
    expect(find.text('Sécurité et connexion'), findsOneWidget);
    expect(find.text('Déconnexion'), findsOneWidget);
    expect(find.text('v${AppConfig.current.appVersion}'), findsOneWidget);
  });

  testWidgets('téléphone, connexions et vérification absents sont dits', (
    tester,
  ) async {
    await _open(
      tester,
      handler: (call) =>
          call.path == '/me' ? Fixtures.me(verifiedAt: null) : _api(call),
    );

    expect(find.text('Non vérifié'), findsOneWidget);
    expect(find.text('Vérifié'), findsNothing);
    expect(find.text('Non renseigné'), findsOneWidget);
    expect(find.text('Aucune connexion précédente'), findsOneWidget);
  });

  testWidgets('le crayon et « Modifier » ouvrent l’édition du profil', (
    tester,
  ) async {
    final app = await _open(tester);

    await tester.tap(find.byTooltip('Modifier mon profil'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.accountProfileEdit);
    app.router.pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Sécurité et connexion'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.accountProfileEdit);
  });

  testWidgets('« Changer » mène au choix d’espace', (tester) async {
    final app = await _open(tester);

    await tester.tap(find.text('Changer'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.spaceChoice);
    expect(find.text('Espaces de travail'), findsOneWidget);
  });

  testWidgets('sécurité et suppression de compte mènent à leurs écrans', (
    tester,
  ) async {
    final app = await _open(tester);
    await tester.scrollUntilVisible(
      find.text('Supprimer mon compte'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.tap(find.text('Sécurité et connexion'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.accountSecurity);
    app.router.pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Supprimer mon compte'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.accountDeletion);
  });

  testWidgets('un espace ouvre son accueil', (tester) async {
    final app = await _open(tester);

    await tester.tap(find.text('Locataire'));
    await tester.pumpAndSettle();

    expect(app.router.current.name, RouteName.tenantHome);
  });

  testWidgets('la déconnexion demande confirmation puis révoque le jeton', (
    tester,
  ) async {
    final app = await _open(tester);
    await tester.scrollUntilVisible(
      find.text('Déconnexion'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    expect(find.text('Attention'), findsOneWidget);
    expect(
      find.text(
        'Vous êtes sur le point de vous déconnecter, voulez-vous continuer ?',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Non'));
    await tester.pumpAndSettle();
    expect(app.api.calls.where((c) => c.path == '/auth/token'), isEmpty);
    expect(app.router.current.name, RouteName.accountProfile);

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, continuer'));
    await tester.pumpAndSettle();

    expect(
      app.api.calls.where(
        (c) => c.method == 'DELETE' && c.path == '/auth/token',
      ),
      hasLength(1),
    );
    expect(await app.tokens.read(), isNull);
    expect(app.router.current.name, RouteName.explore);
  });

  testWidgets('la déconnexion signale une révocation non confirmée', (
    tester,
  ) async {
    final app = await _open(
      tester,
      handler: (call) => call.method == 'DELETE' && call.path == '/auth/token'
          ? problem(500, 'server_error', 'Erreur serveur.')
          : _api(call),
    );
    await tester.scrollUntilVisible(
      find.text('Déconnexion'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    await tester.tap(find.text('Déconnexion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui, continuer'));
    await tester.pumpAndSettle();

    expect(await app.tokens.read(), isNull);
    expect(
      find.textContaining(
        'la révocation de la session n’a pas pu être confirmée',
      ),
      findsOneWidget,
    );
  });

  testWidgets('les espaces en échec se rechargent', (tester) async {
    var failing = true;
    await _open(
      tester,
      handler: (call) {
        if (call.path == '/me/profiles' && failing) {
          return problem(500, 'server_error', 'Service indisponible.');
        }
        if (call.path == '/me/profiles') return Fixtures.profiles(_spaces);
        return _api(call);
      },
    );

    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Agence Rhône Immo'), findsNothing);

    failing = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(find.text('Agence Rhône Immo'), findsOneWidget);
  });

  testWidgets('sans espace rattaché, la section le dit', (tester) async {
    await _open(tester, profiles: const []);

    expect(
      find.text(
        'Aucun espace professionnel, propriétaire ou locataire n’est rattaché à ce compte.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('déconnecté, la connexion est demandée', (tester) async {
    await _open(tester, signedIn: false);

    expect(find.text('Connexion requise'), findsOneWidget);
    expect(find.text('Mon profil'), findsOneWidget);
    expect(find.text('Koffi Adjovi'), findsNothing);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
