import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/deep_link_guard.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/features/auth/models/social_credential.dart';
import 'package:eguardimmo/features/auth/screens/login_screen.dart';
import 'package:eguardimmo/features/auth/screens/new_password_screen.dart';
import 'package:eguardimmo/features/auth/services/auth_service.dart';
import 'package:eguardimmo/features/auth/viewmodels/reset_password_viewmodel.dart';
import 'package:eguardimmo/features/auth/widgets/register_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const _token = 'abcdefghijklmnopqrstuvwxyz0123456789';
const _password = 'MotDePasse-2026'; // gitleaks:allow

Object? _market(RecordedCall call) {
  if (call.path == '/marketplace/listings') {
    return Fixtures.listingsPage([Fixtures.listing()]);
  }
  if (call.path == '/marketplace/favorites') return Fixtures.page([]);
  return null;
}

final _terms = find
    .descendant(
      of: find.byType(TermsRow),
      matching: find.byType(GestureDetector),
    )
    .first;

Future<void> _fill(WidgetTester tester, int index, String text) =>
    tester.enterText(find.byType(TextField).at(index), text);

Future<Harness> _open(
  WidgetTester tester,
  String location,
  FakeHandler handler, {
  FakeSocialSignIn? social,
}) => pumpApp(
  tester,
  signedIn: false,
  location: location,
  handler: handler,
  social: social,
  size: const Size(390, 1400),
);

void main() {
  group('Inscription', () {
    testWidgets('chemin nominal : compte créé puis écran d’activation', (
      tester,
    ) async {
      final app = await _open(
        tester,
        RouteName.register,
        (call) => call.path == '/auth/mobile/register'
            ? {
                'data': {'status': 'registered'},
              }
            : _market(call),
      );
      await _fill(tester, 0, ' Koffi Adjovi ');
      await _fill(tester, 1, 'Koffi.Adjovi@Exemple.fr');
      await _fill(tester, 2, _password);
      await tester.tap(_terms);
      await tester.pump();
      await tester.tap(find.text('Créer mon compte'));
      await tester.pumpAndSettle();

      final call = app.api.calls.singleWhere(
        (c) => c.path == '/auth/mobile/register',
      );
      expect(call.authenticated, isFalse);
      expect(call.body, {
        'name': 'Koffi Adjovi',
        'email': 'koffi.adjovi@exemple.fr',
        'password': _password,
        'password_confirmation': _password,
        'intended_profile': 'individual_landlord',
      });
      expect(find.text('Confirmez votre adresse e-mail'), findsOneWidget);
      expect(find.text('koffi.adjovi@exemple.fr'), findsOneWidget);
    });

    testWidgets('le nom prend les majuscules', (tester) async {
      await _open(tester, RouteName.register, _market);
      expect(
        tester
            .widget<TextField>(find.byType(TextField).first)
            .textCapitalization,
        TextCapitalization.words,
      );
    });

    testWidgets('conditions non acceptées : aucun appel, message affiché', (
      tester,
    ) async {
      final app = await _open(tester, RouteName.register, _market);
      await _fill(tester, 0, 'Koffi Adjovi');
      await _fill(tester, 1, 'koffi@exemple.fr');
      await _fill(tester, 2, _password);
      await tester.tap(find.text('Créer mon compte'));
      await tester.pumpAndSettle();

      expect(
        find.text('Acceptez les conditions d’utilisation pour continuer.'),
        findsOneWidget,
      );
      expect(
        app.api.calls.where((c) => c.path == '/auth/mobile/register'),
        isEmpty,
      );
    });

    testWidgets('locataire : sur invitation seulement, pas de formulaire', (
      tester,
    ) async {
      await _open(tester, RouteName.register, _market);
      await tester.tap(find.textContaining('Locataire'));
      await tester.pumpAndSettle();

      expect(find.textContaining('uniquement sur invitation'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('erreur de validation du serveur : affichée sous le champ', (
      tester,
    ) async {
      await _open(
        tester,
        RouteName.register,
        (call) => call.path == '/auth/mobile/register'
            ? problem(
                422,
                'validation_failed',
                'Le mot de passe est trop court.',
                fieldErrors: {
                  'password': ['Le mot de passe est trop court.'],
                },
              )
            : _market(call),
      );
      await _fill(tester, 0, 'Koffi Adjovi');
      await _fill(tester, 1, 'koffi@exemple.fr');
      await _fill(tester, 2, 'abc');
      await tester.tap(_terms);
      await tester.pump();
      await tester.tap(find.text('Créer mon compte'));
      await tester.pumpAndSettle();

      expect(find.text('Le mot de passe est trop court.'), findsOneWidget);
    });
  });

  group('Connexion sociale', () {
    testWidgets('aucun fournisseur configuré : message, aucun appel', (
      tester,
    ) async {
      final app = await _open(tester, RouteName.login, _market);
      await tester.tap(find.text('Continuer avec Google'));
      await tester.pumpAndSettle();
      expect(find.textContaining('n’est pas disponible'), findsOneWidget);
      expect(app.api.calls.where((c) => c.path.startsWith('/auth/')), isEmpty);
    });

    testWidgets('Google : jeton d’identité envoyé, session ouverte', (
      tester,
    ) async {
      final social = FakeSocialSignIn(
        available: {SocialProvider.google},
        result: const SocialCredential(
          idToken: 'jeton-google',
          nonce: 'nonce-de-seize-car-ou-plus',
        ),
      );
      final app = await _open(tester, RouteName.login, (call) {
        if (call.path == '/auth/social/google/token') {
          return Fixtures.loginToken();
        }
        return _market(call);
      }, social: social);

      app.api.handler = appHandler((call) {
        if (call.path == '/auth/social/google/token') {
          return Fixtures.loginToken();
        }
        return _market(call);
      });
      await tester.tap(find.text('Continuer avec Google'));
      await tester.pumpAndSettle();

      final call = app.api.calls.singleWhere(
        (c) => c.path == '/auth/social/google/token',
      );
      final body = call.body! as Map;
      expect(body['id_token'], 'jeton-google');
      expect(body['nonce'], 'nonce-de-seize-car-ou-plus');
      expect(body['intent'], 'login');
      expect(call.authenticated, isFalse);
      expect(app.tokens.token, Fixtures.token);
    });

    testWidgets('annulation : rien d’envoyé, aucune erreur', (tester) async {
      final app = await _open(
        tester,
        RouteName.login,
        _market,
        social: FakeSocialSignIn(available: {SocialProvider.apple}),
      );
      await tester.tap(find.text('Continuer avec Apple'));
      await tester.pumpAndSettle();

      expect(app.api.calls.where((c) => c.path.startsWith('/auth/')), isEmpty);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  group('Mot de passe oublié', () {
    testWidgets('demande puis écran de réponse neutre', (tester) async {
      final app = await _open(
        tester,
        RouteName.forgotPassword,
        (call) => call.path == '/auth/mobile/password-reset'
            ? {
                'data': {'status': 'sent'},
              }
            : _market(call),
      );
      await _fill(tester, 0, ' Koffi@Exemple.fr ');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();

      final call = app.api.calls.singleWhere(
        (c) => c.path == '/auth/mobile/password-reset',
      );
      expect(call.body, {'email': 'koffi@exemple.fr'});
      expect(find.text('Vérifiez vos e-mails'), findsOneWidget);
    });

    testWidgets('renvoi : bloqué 60 s puis envoyé, réponse neutre', (
      tester,
    ) async {
      final app = await _open(
        tester,
        RouteName.forgotPassword,
        (call) => call.path == '/auth/mobile/password-reset'
            ? {
                'data': {'status': 'sent'},
              }
            : _market(call),
      );
      await _fill(tester, 0, 'koffi@exemple.fr');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();

      expect(find.text('Renvoyer dans 60 s'), findsOneWidget);
      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.text('Renvoyer l’e-mail'));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(
        app.api.calls.where((c) => c.path == '/auth/mobile/password-reset'),
        hasLength(2),
      );
      expect(find.textContaining('Si un compte correspond'), findsWidgets);
      await tester.pump(const Duration(seconds: 61));
    });

    testWidgets('trop de demandes (429) : message, pas de crash', (
      tester,
    ) async {
      await _open(
        tester,
        RouteName.forgotPassword,
        (call) => call.path == '/auth/mobile/password-reset'
            ? const ApiException(
                statusCode: 429,
                message: 'Trop de demandes.',
                code: 'too_many_requests',
                retryAfterSeconds: 60,
              )
            : _market(call),
      );
      await _fill(tester, 0, 'koffi@exemple.fr');
      await tester.tap(find.text('Envoyer le lien'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Réessayez dans 1 min'), findsOneWidget);
    });
  });

  group('Activation', () {
    testWidgets('renvoi de l’e-mail de vérification après l’attente', (
      tester,
    ) async {
      final app = await _open(tester, RouteName.register, (call) {
        if (call.path == '/auth/mobile/register') {
          return {
            'data': {'status': 'registered'},
          };
        }
        if (call.path == '/auth/email/verification-notification') {
          return {
            'data': {'status': 'sent'},
          };
        }
        return _market(call);
      });
      await _fill(tester, 0, 'Koffi Adjovi');
      await _fill(tester, 1, 'koffi@exemple.fr');
      await _fill(tester, 2, _password);
      await tester.tap(_terms);
      await tester.pump();
      await tester.tap(find.text('Créer mon compte'));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 61));
      await tester.tap(find.text('Renvoyer l’e-mail'));
      await tester.pump(const Duration(seconds: 1));

      final call = app.api.calls.singleWhere(
        (c) => c.path == '/auth/email/verification-notification',
      );
      expect(call.body, {'email': 'koffi@exemple.fr'});
      expect(call.authenticated, isFalse);
      await tester.pump(const Duration(seconds: 61));
    });
  });

  group('Nouveau mot de passe', () {
    test(
      'le lien profond n’est accepté qu’avec une adresse et un jeton valides',
      () {
        final good = DeepLinkGuard.resolve(
          Uri.parse(
            '/mot-de-passe/nouveau?jeton=$_token&email=koffi@exemple.fr',
          ),
        );
        expect(good?.name, RouteName.newPassword);
        expect(
          good?.arguments,
          const ResetPasswordArgs('koffi@exemple.fr', _token),
        );
        expect(
          DeepLinkGuard.resolve(
            Uri.parse('/mot-de-passe/nouveau?jeton=x&email=y'),
          ),
          isNull,
        );
        expect(
          DeepLinkGuard.resolve(Uri.parse('/mot-de-passe/nouveau')),
          isNull,
        );
      },
    );

    testWidgets('lien valide : mot de passe enregistré, retour connexion', (
      tester,
    ) async {
      final app = await _open(tester, RouteName.login, (call) {
        if (call.path == '/auth/password-reset/status') {
          return {
            'data': {'status': 'valid'},
          };
        }
        if (call.path == '/auth/mobile/password-reset/confirm') {
          return {
            'data': {'status': 'reset'},
          };
        }
        return _market(call);
      });
      await receiveLink(
        tester,
        '/mot-de-passe/nouveau?jeton=$_token&email=koffi@exemple.fr',
      );
      expect(find.byType(NewPasswordScreen), findsOneWidget);

      await _fill(tester, 0, 'court');
      await _fill(tester, 1, 'court');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ne respecte pas les règles'), findsOneWidget);
      expect(app.api.calls.where((c) => c.path.endsWith('/confirm')), isEmpty);

      await _fill(tester, 0, _password);
      await _fill(tester, 1, 'Autre-2026-mdp');
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.textContaining('ne correspond pas'), findsOneWidget);

      await _fill(tester, 1, _password);
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();

      final call = app.api.calls.singleWhere(
        (c) => c.path == '/auth/mobile/password-reset/confirm',
      );
      expect(call.body, {
        'email': 'koffi@exemple.fr',
        'token': _token,
        'password': _password,
        'password_confirmation': _password,
      });
      expect(find.text('Mot de passe modifié'), findsOneWidget);
    });

    testWidgets('pendant la vérification du lien, un retour est proposé', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => ResetPasswordViewModel(
              AuthService(
                FakeApiClient((_) => null),
                MemoryTokenStorage(),
                deviceName: 'test',
              ),
              email: 'koffi@exemple.fr',
              token: _token,
            ),
            child: const NewPasswordScreen(),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel('Retour'), findsOneWidget);
    });

    testWidgets('lien expiré : proposition d’un nouveau lien', (tester) async {
      await _open(tester, RouteName.login, (call) {
        if (call.path == '/auth/password-reset/status') {
          return {
            'data': {'status': 'expired'},
          };
        }
        return _market(call);
      });
      await receiveLink(
        tester,
        '/mot-de-passe/nouveau?jeton=$_token&email=koffi@exemple.fr',
      );

      expect(find.text('Lien expiré'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });
  });

  group('Langue et pays', () {
    testWidgets('la langue choisie part en Accept-Language', (tester) async {
      final app = await _open(tester, RouteName.login, _market);
      await tester.tap(find.textContaining('Français').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(app.api.acceptLanguage, 'en');
    });
  });
}
