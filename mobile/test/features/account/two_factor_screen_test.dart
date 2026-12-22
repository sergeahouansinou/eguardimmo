import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/account/widgets/two_factor/active_step.dart';
import 'package:eguardimmo/features/account/widgets/two_factor/qr_code_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import 'security_backend.dart';

Future<void> _tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pump();
  await tester.tap(find.text(label));
  await settle(tester);
}

Future<void> _startActivation(WidgetTester tester) async {
  await typeInto(tester, fieldAt(0), goodPassword);
  await _tapText(tester, 'Commencer');
}

Future<void> _verifyCode(WidgetTester tester, String code) async {
  await typeInto(tester, fieldAt(0), code);
  await _tapText(tester, 'Vérifier le code');
}

const _codeRejected =
    'Code incorrect ou déjà utilisé. Attendez le prochain code de votre application, puis réessayez.';

Future<void> _activate(WidgetTester tester) async {
  await _startActivation(tester);
  await _verifyCode(tester, goodCode);
}

void main() {
  testWidgets('présentation : étape 1 sur 3 et confirmation du mot de passe', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountTwoFactor, SecurityBackend());
    expect(find.text('Protégez votre compte'), findsOneWidget);
    expect(
      find.textContaining('Google Authenticator, Authy, 1Password'),
      findsOneWidget,
    );
    expect(find.textContaining('Confirmez votre mot de passe'), findsOneWidget);
    expect(find.text('Commencer'), findsOneWidget);
    final field = tester.widget<TextField>(fieldAt(0));
    expect(field.obscureText, isTrue);
    expect(field.enableSuggestions, isFalse);
    expect(field.autocorrect, isFalse);
  });

  testWidgets('sans mot de passe, rien n’est envoyé', (tester) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountTwoFactor, backend);
    await _tapText(tester, 'Commencer');
    expect(
      find.text('Saisissez votre mot de passe pour continuer.'),
      findsOneWidget,
    );
    expect(backend.calls('POST', '/me/two-factor'), isEmpty);
  });

  testWidgets('un mot de passe faux est refusé dans le champ', (tester) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountTwoFactor, backend);
    await typeInto(tester, fieldAt(0), 'mauvais');
    await _tapText(tester, 'Commencer');
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(backend.calls('POST', '/me/two-factor'), isEmpty);
  });

  testWidgets('activation : QR code, clé, code puis codes de secours', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountTwoFactor, backend);
    await _startActivation(tester);
    expect(backend.calls('POST', '/auth/reauthentication').single.body, {
      'password': goodPassword,
    });
    expect(find.text('Scannez le QR code'), findsOneWidget);
    expect(find.byType(QrCodeView), findsOneWidget);
    expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);
    expect(find.text('Copier la clé'), findsOneWidget);

    await _tapText(tester, 'Vérifier le code');
    expect(
      find.text('Saisissez les 6 chiffres affichés dans votre application.'),
      findsOneWidget,
    );
    await _verifyCode(tester, '000000');
    expect(find.text('Code invalide ou expiré. Réessayez.'), findsOneWidget);

    await _verifyCode(tester, goodCode);
    expect(backend.calls('POST', '/me/two-factor/confirmation').last.body, {
      'code': goodCode,
    });
    expect(find.text('Codes de secours'), findsOneWidget);
    expect(
      find.text(
        '8 codes à usage unique. Conservez-les hors de votre téléphone.',
      ),
      findsOneWidget,
    );
    for (final code in ['AAAA-1111', 'HHHH-8888']) {
      expect(find.text(code), findsOneWidget);
    }

    await _tapText(tester, 'Terminer l’activation');
    expect(
      find.text('Confirmez avoir conservé vos codes pour terminer.'),
      findsOneWidget,
    );
    await tester.tap(
      find.text('J’ai conservé mes codes de secours en lieu sûr'),
    );
    await tester.pump();
    await _tapText(tester, 'Terminer l’activation');
    expect(find.text('Double authentification activée'), findsWidgets);
    expect(find.text('Activée'), findsOneWidget);
    expect(find.text('8 codes restants sur 8'), findsOneWidget);
    expect(find.text('AAAA-1111'), findsNothing);
  });

  testWidgets('copier la clé et les codes : presse-papiers vidé après 60 s', (
    tester,
  ) async {
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clip = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        if (call.method == 'Clipboard.getData') {
          return <String, Object?>{'text': clip};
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
    await openAccount(tester, RouteName.accountTwoFactor, SecurityBackend());
    await _startActivation(tester);
    await _tapText(tester, 'Copier la clé');
    expect(clip, 'JBSWY3DPEHPK3PXP');
    expect(find.text('Clé copiée'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    expect(clip, isEmpty);

    await _verifyCode(tester, goodCode);
    await _tapText(tester, 'Copier les codes');
    expect(clip, startsWith('AAAA-1111\nBBBB-2222'));
    expect(find.text('Codes de secours copiés'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    expect(clip, isEmpty);
  });

  testWidgets('Retour revient à la confirmation du mot de passe', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountTwoFactor, SecurityBackend());
    await _startActivation(tester);
    await _tapText(tester, 'Retour');
    expect(find.text('Protégez votre compte'), findsOneWidget);
  });

  testWidgets('activation à terminer : la note le signale', (tester) async {
    final backend = SecurityBackend();
    await pumpAccountWith(tester, RouteName.accountTwoFactor, (call) {
      if (call.path == '/me/security') {
        final base = apiObject('account/security');
        final data = Map<String, Object?>.of(
          base['data']! as Map<String, Object?>,
        );
        final factor = Map<String, Object?>.of(
          data['two_factor']! as Map<String, Object?>,
        )..['pending'] = true;
        data['two_factor'] = factor;
        return {'data': data};
      }
      return backend.handle(call);
    });
    expect(
      find.textContaining('activation précédente n’a pas été terminée'),
      findsOneWidget,
    );
  });

  testWidgets('état activé : date, codes restants et désactivation', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountTwoFactor, backend);
    expect(find.text('Double authentification activée'), findsOneWidget);
    expect(find.textContaining('Depuis le 1 nov. 2026'), findsOneWidget);
    expect(find.text('6 codes restants sur 8'), findsOneWidget);
    expect(find.text('Application d’authentification'), findsOneWidget);

    await _tapText(tester, 'Désactiver la double authentification');
    await _tapText(tester, 'Désactiver');
    expect(find.text('Saisissez un code valide à 6 chiffres.'), findsOneWidget);
    expect(backend.calls('DELETE', '/me/two-factor'), isEmpty);

    await typeInto(tester, fieldAt(0), '000000');
    await _tapText(tester, 'Désactiver');
    expect(find.text(_codeRejected), findsOneWidget);
    expect(backend.calls('POST', '/auth/reauthentication'), hasLength(1));
    expect(backend.calls('DELETE', '/me/two-factor'), isEmpty);

    await typeInto(tester, fieldAt(0), goodCode);
    await _tapText(tester, 'Désactiver');
    expect(backend.twoFactor, isFalse);
    expect(backend.calls('POST', '/auth/reauthentication').last.body, {
      'code': goodCode,
    });
    expect(find.text('Protégez votre compte'), findsOneWidget);
  });

  testWidgets(
    'juste après l’activation, un code faux ou rejoué ne désactive rien',
    (tester) async {
      final backend = SecurityBackend();
      await openAccount(tester, RouteName.accountTwoFactor, backend);
      await _activate(tester);
      expect(backend.proven, isTrue);
      await tester.tap(
        find.text('J’ai conservé mes codes de secours en lieu sûr'),
      );
      await tester.pump();
      await _tapText(tester, 'Terminer l’activation');
      await _tapText(tester, 'Désactiver la double authentification');
      final proofs = backend.calls('POST', '/auth/reauthentication').length;

      await typeInto(tester, fieldAt(0), '000000');
      await _tapText(tester, 'Désactiver');
      expect(find.text(_codeRejected), findsOneWidget);
      expect(
        backend.calls('POST', '/auth/reauthentication'),
        hasLength(proofs + 1),
      );
      expect(backend.calls('DELETE', '/me/two-factor'), isEmpty);

      await typeInto(tester, fieldAt(0), goodCode);
      await _tapText(tester, 'Désactiver');
      expect(find.text(_codeRejected), findsOneWidget);
      expect(
        backend.calls('POST', '/auth/reauthentication'),
        hasLength(proofs + 2),
      );
      expect(backend.calls('DELETE', '/me/two-factor'), isEmpty);
      expect(backend.twoFactor, isTrue);

      await typeInto(tester, fieldAt(0), otherCode);
      await _tapText(tester, 'Désactiver');
      expect(backend.calls('POST', '/auth/reauthentication').last.body, {
        'code': otherCode,
      });
      expect(backend.calls('DELETE', '/me/two-factor'), hasLength(1));
      expect(backend.twoFactor, isFalse);
    },
  );

  testWidgets('une double soumission ne prouve et n’écrit qu’une fois', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountTwoFactor, backend);
    final step = tester.widget<ActiveStep>(find.byType(ActiveStep));
    await Future.wait([step.onDisable(goodCode), step.onDisable(goodCode)]);
    await settle(tester);
    expect(backend.calls('POST', '/auth/reauthentication'), hasLength(1));
    expect(backend.calls('DELETE', '/me/two-factor'), hasLength(1));
    expect(find.text('Double authentification désactivée'), findsOneWidget);
  });

  testWidgets('une clé trop longue pour le QR code renvoie à la clé manuelle', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: QrCodeView(data: 'otpauth://totp/${'x' * 400}')),
      ),
    );
    expect(
      find.text(
        'Ce QR code est trop long pour être affiché : saisissez la clé de configuration à la main dans votre application.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Annuler referme la saisie du code de désactivation', (
    tester,
  ) async {
    await openAccount(
      tester,
      RouteName.accountTwoFactor,
      SecurityBackend(twoFactor: true),
    );
    await _tapText(tester, 'Désactiver la double authentification');
    expect(
      find.textContaining('saisissez un code de votre application'),
      findsOneWidget,
    );
    await _tapText(tester, 'Annuler');
    expect(
      find.textContaining('saisissez un code de votre application'),
      findsNothing,
    );
  });

  testWidgets('régénérer : preuve par code, nouveaux codes puis terminer', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountTwoFactor, backend);
    await _tapText(tester, 'Régénérer');
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    await typeInto(tester, fieldAt(0), goodCode);
    await _tapText(tester, 'Confirmer');
    expect(
      backend.calls('POST', '/me/two-factor/recovery-codes'),
      hasLength(2),
    );
    expect(find.text('AAAA-1111'), findsOneWidget);
    await tester.tap(
      find.text('J’ai conservé mes codes de secours en lieu sûr'),
    );
    await tester.pump();
    await _tapText(tester, 'Terminer');
    expect(find.text('AAAA-1111'), findsNothing);
    expect(find.text('Nouveaux codes de secours générés'), findsOneWidget);
    expect(find.text('8 codes restants sur 8'), findsOneWidget);
  });

  testWidgets('renoncer à la preuve n’écrit rien', (tester) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountTwoFactor, backend);
    await _tapText(tester, 'Régénérer');
    await _tapText(tester, 'Annuler');
    expect(
      backend.calls('POST', '/me/two-factor/recovery-codes'),
      hasLength(1),
    );
    expect(find.text('6 codes restants sur 8'), findsOneWidget);
  });

  testWidgets('aucun débordement à 320 px, texte à 200 %, sur chaque étape', (
    tester,
  ) async {
    await openAccount(
      tester,
      RouteName.accountTwoFactor,
      SecurityBackend(),
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    await _activate(tester);
    expect(find.text('Codes de secours'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
