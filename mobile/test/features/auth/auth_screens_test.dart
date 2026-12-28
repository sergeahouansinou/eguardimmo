import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

Object? _market(RecordedCall call) {
  if (call.path == '/marketplace/listings') {
    return Fixtures.listingsPage([Fixtures.listing()]);
  }
  if (call.path == '/marketplace/favorites') return Fixtures.page([]);
  return null;
}

Future<void> _fill(WidgetTester tester, int index, String text) async {
  await tester.enterText(find.byType(TextField).at(index), text);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('Connexion', () {
    testWidgets('chemin nominal : jeton stocké, retour à l’écran appelant', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        signedIn: false,
        handler: (call) {
          if (call.path == '/auth/token') return Fixtures.loginToken();
          return _market(call);
        },
      );
      await tester.tap(find.byTooltip('Se connecter'));
      await tester.pumpAndSettle();
      expect(app.router.current, const AppLocation(RouteName.login));

      await _fill(tester, 0, 'jeanne@exemple.fr');
      await _fill(tester, 1, 'motdepasse-solide');
      app.api.handler = appHandler((call) {
        if (call.path == '/auth/token') return Fixtures.loginToken();
        return _market(call);
      });
      await tester.tap(
        find.widgetWithText(ElevatedButton, 'Se connecter').evaluate().isEmpty
            ? find.text('Se connecter').last
            : find.widgetWithText(ElevatedButton, 'Se connecter'),
      );
      await tester.pumpAndSettle();

      final login = app.api.calls.singleWhere((c) => c.path == '/auth/token');
      expect((login.body! as Map)['email'], 'jeanne@exemple.fr');
      expect((login.body! as Map)['device_name'], isNotEmpty);
      expect(login.authenticated, isFalse);
      expect(app.tokens.token, Fixtures.token);
      expect(app.router.current, const AppLocation(RouteName.explore));
      expect(profileButton('Voyageur'), findsOneWidget);
    });

    testWidgets('champs vides : validation, aucun appel', (tester) async {
      final app = await pumpApp(
        tester,
        signedIn: false,
        handler: _market,
        location: RouteName.login,
      );
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();
      expect(app.api.calls.where((c) => c.path == '/auth/token'), isEmpty);
    });

    testWidgets('double authentification : défi puis code', (tester) async {
      final app = await pumpApp(
        tester,
        signedIn: false,
        location: RouteName.login,
        handler: (call) {
          if (call.path == '/auth/token') return Fixtures.loginChallenge();
          if (call.path == '/auth/token/two-factor') {
            return Fixtures.loginToken();
          }
          return _market(call);
        },
      );
      await _fill(tester, 0, 'jeanne@exemple.fr');
      await _fill(tester, 1, 'motdepasse-solide');
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();
      expect(find.text('Vérification en deux étapes'), findsOneWidget);
      expect(app.tokens.token, isNull);

      await tester.enterText(find.byType(TextField), '12');
      await tester.ensureVisible(find.text('Valider'));
      await tester.tap(find.text('Valider'));
      await tester.pumpAndSettle();
      expect(find.text('Saisissez les 6 chiffres du code.'), findsOneWidget);
      expect(
        app.api.calls.where((c) => c.path == '/auth/token/two-factor'),
        isEmpty,
      );

      app.api.handler = appHandler((call) {
        if (call.path == '/auth/token/two-factor') return Fixtures.loginToken();
        return _market(call);
      });
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();

      final two = app.api.calls.singleWhere(
        (c) => c.path == '/auth/token/two-factor',
      );
      expect((two.body! as Map)['challenge'], 'c' * 64);
      expect((two.body! as Map)['code'], '123456');
      expect(app.tokens.token, Fixtures.token);
    });

    testWidgets('code par e-mail : envoi, décompte, retour, connexion', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        signedIn: false,
        location: RouteName.login,
        handler: (call) => switch (call.path) {
          '/auth/token' => Fixtures.loginChallenge(),
          '/auth/token/two-factor/email' => Fixtures.emailCodeSent(),
          '/auth/token/two-factor' => Fixtures.loginToken(),
          _ => _market(call),
        },
      );
      await _fill(tester, 0, 'jeanne@exemple.fr');
      await _fill(tester, 1, 'motdepasse-solide');
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.text('Recevoir un code par e-mail'));
      expect(find.text('Renvoyer dans 1 min'), findsOneWidget);
      await tester.pump(const Duration(seconds: 15));
      expect(find.text('Renvoyer dans 45 s'), findsOneWidget);

      await _tapVisible(tester, find.text('Utiliser le code de l’application'));
      expect(find.textContaining('application d’auth'), findsOneWidget);
      await _tapVisible(tester, find.text('Recevoir un code par e-mail'));
      await tester.pump(const Duration(seconds: 46));
      expect(find.text('Renvoyer le code'), findsOneWidget);
      expect(
        app.api.calls.where((c) => c.path.endsWith('/email')),
        hasLength(1),
      );

      app.api.handler = appHandler(
        (call) => call.path == '/auth/token/two-factor'
            ? Fixtures.loginToken()
            : _market(call),
      );
      await tester.enterText(find.byType(TextField), '654321');
      await tester.pumpAndSettle();
      final sent = app.api.calls.singleWhere(
        (c) => c.path == '/auth/token/two-factor',
      );
      expect(sent.body, {'challenge': 'c' * 64, 'email_code': '654321'});
      expect(app.tokens.token, Fixtures.token);
    });

    testWidgets('après l’envoi, le défi suit expires_in', (tester) async {
      await pumpApp(
        tester,
        signedIn: false,
        location: RouteName.login,
        handler: (call) => switch (call.path) {
          '/auth/token' => Fixtures.loginChallenge(),
          '/auth/token/two-factor/email' => Fixtures.emailCodeSent(),
          _ => _market(call),
        },
      );
      await _fill(tester, 0, 'jeanne@exemple.fr');
      await _fill(tester, 1, 'motdepasse-solide');
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(minutes: 4));
      await _tapVisible(tester, find.text('Recevoir un code par e-mail'));
      expect(
        find.textContaining(RegExp(r'expire dans (10:00|09:5\d)')),
        findsOneWidget,
      );

      await tester.pump(const Duration(minutes: 6));
      expect(find.text('Vérification expirée'), findsNothing);

      await tester.pump(const Duration(minutes: 4, seconds: 1));
      expect(find.text('Vérification expirée'), findsOneWidget);
    });

    testWidgets('défi expiré après 5 minutes : reprise de la connexion', (
      tester,
    ) async {
      await pumpApp(
        tester,
        signedIn: false,
        location: RouteName.login,
        handler: (call) => call.path == '/auth/token'
            ? Fixtures.loginChallenge()
            : _market(call),
      );
      await _fill(tester, 0, 'jeanne@exemple.fr');
      await _fill(tester, 1, 'motdepasse-solide');
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Cette vérification expire dans 05:00.'),
        findsOneWidget,
      );

      await tester.pump(const Duration(minutes: 5, seconds: 1));
      expect(find.text('Vérification expirée'), findsOneWidget);
      await tester.tap(find.text('Reprendre la connexion'));
      await tester.pumpAndSettle();
      expect(find.text('Bon retour parmi nous'), findsOneWidget);
    });

    testWidgets('identifiants refusés : message du serveur, pas de jeton', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        signedIn: false,
        location: RouteName.login,
        handler: (call) => call.path == '/auth/token'
            ? problem(
                422,
                'invalid_credentials',
                'Ces identifiants ne correspondent à aucun compte.',
              )
            : _market(call),
      );
      await _fill(tester, 0, 'jeanne@exemple.fr');
      await _fill(tester, 1, 'mauvais');
      await tester.tap(find.text('Se connecter').last);
      await tester.pumpAndSettle();

      expect(
        find.text('Ces identifiants ne correspondent à aucun compte.'),
        findsOneWidget,
      );
      expect(app.tokens.token, isNull);
    });

    testWidgets('pas de débordement à 320 px, texte à 200 %', (tester) async {
      await pumpApp(
        tester,
        signedIn: false,
        location: RouteName.login,
        handler: _market,
        size: const Size(320, 640),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('Compte', () {
    testWidgets('affiche l’utilisateur et l’état de vérification', (
      tester,
    ) async {
      await pumpApp(tester, handler: _market, location: RouteName.account);
      expect(find.text('Jeanne Martin'), findsWidgets);
      expect(find.text('jeanne@exemple.fr'), findsOneWidget);
      expect(
        find.textContaining('Confirmez votre adresse e-mail'),
        findsNothing,
      );
    });

    testWidgets('e-mail non vérifié : avertissement', (tester) async {
      await pumpApp(
        tester,
        location: RouteName.account,
        handler: (call) =>
            call.path == '/me' ? Fixtures.me(verifiedAt: null) : _market(call),
      );
      expect(
        find.textContaining('Confirmez votre adresse e-mail'),
        findsOneWidget,
      );
    });

    testWidgets('déconnexion : révocation serveur puis jeton effacé', (
      tester,
    ) async {
      final app = await pumpApp(
        tester,
        handler: _market,
        location: RouteName.account,
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await tester.pumpAndSettle();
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
      expect(app.tokens.token, isNull);
      expect(find.text('Connexion requise'), findsOneWidget);
    });

    testWidgets(
      'révocation non confirmée : jeton local effacé et avertissement',
      (tester) async {
        final app = await pumpApp(
          tester,
          location: RouteName.account,
          handler: (call) =>
              call.method == 'DELETE' ? networkFailure() : _market(call),
        );
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -700));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Déconnexion'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Oui, continuer'));
        await tester.pumpAndSettle();

        expect(app.tokens.token, isNull);
        expect(
          find.textContaining(
            'révocation de la session n’a pas pu être confirmée',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'jeton expiré (401) : retour à l’état déconnecté, jeton effacé',
      (tester) async {
        final app = await pumpApp(
          tester,
          location: RouteName.stays,
          handler: (call) => call.path == '/marketplace/bookings'
              ? problem(401, 'unauthenticated', 'Non authentifié.')
              : _market(call),
        );
        expect(app.tokens.token, isNull);
        expect(find.text('Votre session a expiré'), findsOneWidget);
        expect(find.text('Jeanne Martin'), findsOneWidget);

        await tester.tap(find.text('Pourquoi cette déconnexion ?'));
        await tester.pumpAndSettle();
        expect(find.textContaining('12 heures au maximum'), findsOneWidget);

        await tester.tap(find.text('Me reconnecter'));
        await tester.pumpAndSettle();
        expect(find.text('Bon retour parmi nous'), findsOneWidget);
      },
    );
  });
}
