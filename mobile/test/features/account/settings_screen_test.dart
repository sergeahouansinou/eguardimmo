import 'package:eguardimmo/core/config/app_config.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';

Object? _api(RecordedCall call) => switch (call.path) {
  '/privacy/requests' => apiFixture('account/privacy_requests'),
  '/me/security' => apiFixture('account/security'),
  '/me/sign-in-activity' => apiFixture('account/sign_in_activity'),
  '/notifications/preferences' => apiFixture('notifications/preferences'),
  _ => null,
};

Future<Harness> _open(
  WidgetTester tester, {
  Map<String, Object> preferences = const {},
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: _api,
  location: RouteName.accountSettings,
  preferences: preferences,
  size: size,
  textScale: textScale,
);

Future<void> _scrollTo(WidgetTester tester, Finder target) => tester
    .scrollUntilVisible(target, 200, scrollable: find.byType(Scrollable).first);

void main() {
  const config = AppConfig.current;

  testWidgets('liste les réglages avec leur valeur courante', (tester) async {
    await _open(tester);

    expect(find.text('Paramètres'), findsOneWidget);
    expect(find.text('Pays'), findsNWidgets(2));
    expect(find.text('France'), findsOneWidget);
    expect(find.text('Général'), findsOneWidget);
    expect(find.text('Préférences'), findsOneWidget);
    expect(find.text('Selon l’appareil'), findsOneWidget);
    expect(find.text('Langue'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('E-mail et notifications push'), findsOneWidget);
    expect(find.text('Mettre à jour'), findsOneWidget);
    expect(find.text('v${config.appVersion}'), findsOneWidget);
    expect(find.text('Vos avis comptent'), findsOneWidget);

    await _scrollTo(tester, find.text('Partager l’application'));
    expect(find.text('Confidentialité et sécurité'), findsOneWidget);
    expect(find.text('Sécurité du compte'), findsOneWidget);
    expect(
      find.text('Mot de passe, double authentification, appareils'),
      findsOneWidget,
    );
    expect(find.text('Politique de confidentialité'), findsOneWidget);
    expect(find.text('Consentements et export des données'), findsOneWidget);
    expect(find.text('eGuardImmo v${config.appVersion}'), findsOneWidget);
  });

  testWidgets('l’apparence se choisit dans la feuille et se retient', (
    tester,
  ) async {
    await _open(tester);

    await tester.tap(find.text('Préférences'));
    await tester.pumpAndSettle();
    expect(find.text('Apparence'), findsOneWidget);
    expect(find.text('Clair'), findsOneWidget);
    expect(find.text('Sombre'), findsOneWidget);
    expect(find.text('Système'), findsOneWidget);
    expect(find.text('Fermer'), findsOneWidget);

    await tester.tap(find.text('Sombre'));
    await tester.pumpAndSettle();

    expect(find.text('Apparence'), findsNothing);
    expect(find.text('Apparence enregistrée'), findsOneWidget);
    expect(find.text('Mode sombre'), findsOneWidget);
    final stored = await SharedPreferences.getInstance();
    expect(stored.getString('appearance.mode'), 'dark');
  });

  testWidgets(
    'l’apparence enregistrée est reprise, « Fermer » ne change rien',
    (tester) async {
      await _open(tester, preferences: {'appearance.mode': 'light'});
      expect(find.text('Mode clair'), findsOneWidget);

      await tester.tap(find.text('Préférences'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();

      expect(find.text('Apparence'), findsNothing);
      expect(find.text('Apparence enregistrée'), findsNothing);
      expect(find.text('Mode clair'), findsOneWidget);
    },
  );

  testWidgets('la langue change pour l’application et pour l’API', (
    tester,
  ) async {
    final app = await _open(tester);

    await tester.tap(find.text('Langue'));
    await tester.pumpAndSettle();
    expect(find.text('Choisir la langue'), findsOneWidget);
    expect(
      find.text('L’application s’affiche dans la langue choisie.'),
      findsOneWidget,
    );
    expect(find.text('French'), findsOneWidget);
    expect(find.text('Anglais'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Choisir la langue'), findsNothing);
    expect(find.text('Language: English'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(app.api.acceptLanguage, 'en');
    final stored = await SharedPreferences.getInstance();
    expect(stored.getString('auth.language'), 'en');
  });

  testWidgets(
    'revenir au français l’annonce et fermer la feuille n’écrit rien',
    (tester) async {
      await _open(tester, preferences: {'auth.language': 'en'});
      expect(find.text('English'), findsOneWidget);

      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Choisir la langue'), findsNothing);
      expect(find.text('Language: English'), findsNothing);

      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Français').last);
      await tester.pumpAndSettle();
      expect(find.text('Langue : français'), findsOneWidget);
    },
  );

  testWidgets(
    'les lignes mènent aux écrans de pays, notifications, sécurité et données',
    (tester) async {
      final app = await _open(tester);

      await tester.tap(find.text('France'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.accountCountry);
      app.router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.accountNotificationPrefs);
      app.router.pop();
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.text('Sécurité du compte'));
      await tester.tap(find.text('Sécurité du compte'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.accountSecurity);
      app.router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Politique de confidentialité'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.accountPrivacy);
    },
  );

  testWidgets(
    '« Mettre à jour » et « Vos avis comptent » ouvrent la fiche de l’application',
    (tester) async {
      final app = await _open(tester);

      await tester.tap(find.text('Mettre à jour'));
      await tester.pumpAndSettle();
      expect(app.opener.opened, [Uri.parse(config.storeUrl)]);
      expect(find.text('Page de l’application ouverte'), findsOneWidget);

      await tester.tap(find.text('Vos avis comptent'));
      await tester.pumpAndSettle();
      expect(app.opener.opened, hasLength(2));
      expect(find.text('Page de l’application ouverte'), findsOneWidget);
      expect(find.text('Merci pour votre avis'), findsNothing);
    },
  );

  testWidgets('une fiche d’application impossible à ouvrir est signalée', (
    tester,
  ) async {
    final app = await _open(tester);
    app.opener.opens = false;

    await tester.tap(find.text('Vos avis comptent'));
    await tester.pumpAndSettle();

    expect(
      find.text('La page de l’application n’a pas pu être ouverte.'),
      findsOneWidget,
    );
    expect(find.text('Merci pour votre avis'), findsNothing);
  });

  testWidgets('partager copie le lien de l’application', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add(
            (call.arguments as Map<Object?, Object?>)['text']! as String,
          );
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
    await _open(tester);
    await _scrollTo(tester, find.text('Partager l’application'));

    await tester.tap(find.text('Partager l’application'));
    await tester.pumpAndSettle();

    expect(copied, [config.storeUrl]);
    expect(find.text('Lien de l’application copié'), findsOneWidget);
  });

  testWidgets('une copie impossible n’annonce pas de succès', (tester) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'unavailable');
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
    await _open(tester);
    await _scrollTo(tester, find.text('Partager l’application'));

    await tester.tap(find.text('Partager l’application'));
    await tester.pumpAndSettle();

    expect(find.text('Le lien n’a pas pu être copié.'), findsOneWidget);
    expect(find.text('Lien de l’application copié'), findsNothing);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 1.0), (375.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Langue'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
