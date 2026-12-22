import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';

const otherDevice = '0193e100-0000-7000-8000-000000000002';
const goodPassword = 'secret-de-test';
const goodCode = '123456';
const otherCode = '654321';

Map<String, Object?> proofBody() => {
  'data': {
    'method': 'password',
    'confirmed_at': '2026-11-15T12:00:00+00:00',
    'expires_at': '2026-11-15T12:10:00+00:00',
  },
};

Object reauthRequired() => problem(
  403,
  'reauthentication_required',
  'Confirmez votre identité pour continuer.',
);

/// Faux serveur Identity/Privacy : la preuve (`proven`) se pose avec le bon
/// mot de passe (sans 2FA) ou un bon code (avec 2FA) ; les routes sensibles
/// répondent 403 `reauthentication_required` tant qu'elle manque. Comme le
/// serveur, un code TOTP n'est accepté qu'une fois (anti-rejeu) et l'activation
/// de la 2FA pose une preuve `totp` avec le code qui vient d'être consommé.
class SecurityBackend({
  var bool twoFactor = false,
  var bool proven = false,
  final bool hasPassword = true,
  final bool singleDevice = false,
  final bool noRequests = false,
}) {
  bool deleted = false;
  final Set<String> usedCodes = {};
  var proofAttempts = 0;
  final List<RecordedCall> log = [];

  List<RecordedCall> calls(String method, String path) => [
    for (final call in log)
      if (call.method == method && call.path == path) call,
  ];

  Object? handle(RecordedCall call) {
    log.add(call);
    final body = call.body;
    switch ((call.method, call.path)) {
      case ('POST', '/auth/reauthentication'):
        proofAttempts++;
        final map = body is Map<String, Object?>
            ? body
            : const <String, Object?>{};
        final code = map['code'];
        final fresh =
            (code == goodCode || code == otherCode) &&
            !usedCodes.contains(code);
        final ok = twoFactor
            ? fresh || map['recovery_code'] == 'AAAA-1111'
            : map['password'] == goodPassword;
        if (twoFactor && fresh) usedCodes.add('$code');
        if (!ok) {
          return problem(
            422,
            'reauthentication_invalid',
            'La confirmation est invalide.',
          );
        }
        proven = true;
        return proofBody();
      case ('GET', '/me/security'):
        final base = apiObject(
          twoFactor ? 'account/security_two_factor' : 'account/security',
        );
        final data = Map<String, Object?>.of(
          base['data']! as Map<String, Object?>,
        )..['has_password'] = hasPassword;
        return {'data': data};
      case ('GET', '/me/sign-in-activity'):
        return apiFixture('account/sign_in_activity');
      case ('GET', '/me/devices'):
        final all = apiObject('account/devices');
        if (!singleDevice) return all;
        final list = (all['data']! as List<Object?>).take(1).toList();
        return {'data': list};
      case ('DELETE', '/me/devices/$otherDevice'):
        return null;
      case ('DELETE', '/me/devices'):
        return proven
            ? {
                'data': {'revoked': 1},
              }
            : reauthRequired();
      case ('PUT', '/me/password'):
        if (!proven) return reauthRequired();
        final map = body! as Map<String, Object?>;
        if (map['current_password'] != goodPassword) {
          return problem(
            422,
            'validation_failed',
            'Les données fournies sont invalides.',
            fieldErrors: {
              'current_password': ['Le mot de passe actuel est incorrect.'],
            },
          );
        }
        return null;
      case ('POST', '/me/two-factor'):
        return proven
            ? apiFixture('account/two_factor_setup')
            : reauthRequired();
      case ('POST', '/me/two-factor/confirmation'):
        final map = body! as Map<String, Object?>;
        if (map['code'] != goodCode) {
          return problem(
            422,
            'validation_failed',
            'Les données fournies sont invalides.',
            fieldErrors: {
              'code': ['Le code est invalide.'],
            },
          );
        }
        twoFactor = true;
        proven = true;
        usedCodes.add(goodCode);
        return apiFixture('account/recovery_codes');
      case ('POST', '/me/two-factor/recovery-codes'):
        return proven ? apiFixture('account/recovery_codes') : reauthRequired();
      case ('DELETE', '/me/two-factor'):
        if (!proven) return reauthRequired();
        twoFactor = false;
        return null;
      case ('GET', '/notifications/preferences'):
        return apiFixture('account/consent_preferences');
      case ('PUT', '/notifications/preferences'):
        return apiFixture('account/consent_preferences');
      case ('GET', '/privacy/requests'):
        return noRequests
            ? {'data': <Object?>[]}
            : apiFixture('account/privacy_requests');
      case ('POST', '/privacy/requests'):
        final kind = (body! as Map<String, Object?>)['kind'];
        final sensitive = {'access', 'portability', 'erasure'}.contains(kind);
        if (sensitive && !proven) return reauthRequired();
        return apiFixture('account/privacy_created');
      case ('DELETE', '/me'):
        if (!proven) return reauthRequired();
        deleted = true;
        return null;
    }
    if (call.method == 'DOWNLOAD') {
      return proven
          ? Uint8List.fromList('{"request":{}}'.codeUnits)
          : reauthRequired();
    }
    return null;
  }
}

Future<Harness> pumpAccountWith(
  WidgetTester tester,
  String location,
  FakeHandler handler, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: handler,
  location: location,
  size: size,
  textScale: textScale,
);

Future<Harness> openAccount(
  WidgetTester tester,
  String location,
  SecurityBackend backend, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpAccountWith(
  tester,
  location,
  backend.handle,
  size: size,
  textScale: textScale,
);

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder fieldAt(int index) => find.byType(TextField).at(index);

/// Saisie d'un champ : un tour d'image entre la prise de focus et le texte,
/// sans quoi le texte part dans le champ précédemment actif.
Future<void> typeInto(WidgetTester tester, Finder field, String text) async {
  await tester.tap(field);
  await tester.pump();
  await tester.enterText(field, text);
  await tester.pump();
}
