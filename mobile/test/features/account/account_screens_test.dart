import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';

const _otherDevice = '0193e100-0000-7000-8000-000000000002';

Map<String, Object?> _proof() => {
  'data': {
    'method': 'password',
    'confirmed_at': '2026-11-15T12:00:00+00:00',
    'expires_at': '2026-11-15T12:10:00+00:00',
  },
};

class _Backend() {
  var proven = false;
  var twoFactor = false;

  Object? handle(RecordedCall call) {
    switch ((call.method, call.path)) {
      case ('POST', '/auth/reauthentication'):
        proven = true;
        return _proof();
      case ('PATCH', '/me'):
        return apiFixture('account/me_updated');
      case ('PUT', '/me/phone'):
        return proven
            ? apiFixture('account/me_updated')
            : problem(
                403,
                'reauthentication_required',
                'Confirmez votre identité pour continuer.',
              );
      case ('GET', '/me/security'):
        return apiFixture(
          twoFactor ? 'account/security_two_factor' : 'account/security',
        );
      case ('GET', '/me/sign-in-activity'):
        return apiFixture('account/sign_in_activity');
      case ('GET', '/me/devices'):
        return apiFixture('account/devices');
      case ('DELETE', '/me/devices/$_otherDevice'):
        return null;
      case ('DELETE', '/me/devices'):
        return proven
            ? {
                'data': {'revoked': 1},
              }
            : problem(
                403,
                'reauthentication_required',
                'Confirmez votre identité pour continuer.',
              );
      case ('POST', '/me/two-factor'):
        return proven
            ? apiFixture('account/two_factor_setup')
            : problem(
                403,
                'reauthentication_required',
                'Confirmez votre identité pour continuer.',
              );
      case ('POST', '/me/two-factor/confirmation'):
        twoFactor = true;
        return apiFixture('account/recovery_codes');
      case ('GET', '/privacy/requests'):
        return apiFixture('account/privacy_requests');
      case ('POST', '/privacy/requests'):
        return apiFixture('account/privacy_created');
      case ('DELETE', '/me'):
        return null;
    }
    return null;
  }
}

Future<Harness> _open(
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

Future<void> _openSheet(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _proveWith(WidgetTester tester) async {
  await _openSheet(tester);
  expect(find.text('Confirmez votre identité'), findsOneWidget);
  await tester.tap(find.text('Mot de passe').last);
  await _openSheet(tester);
  await tester.enterText(find.byType(TextFormField).last, 'secret-de-test');
  await tester.tap(find.text('Confirmer'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le nom modifié est envoyé puis affiché', (tester) async {
    final harness = await _open(
      tester,
      RouteName.accountProfile,
      _Backend().handle,
    );
    expect(find.text('Jeanne Martin'), findsOneWidget);
    await tester.tap(find.text('Nom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Jeanne Dupont');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    final patch = harness.api.calls.singleWhere((c) => c.method == 'PATCH');
    expect(patch.body, {'name': 'Jeanne Dupont'});
    expect(find.text('Jeanne Dupont'), findsOneWidget);
  });

  testWidgets('un nom trop court est refusé sans appel serveur', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      RouteName.accountProfile,
      _Backend().handle,
    );
    await tester.tap(find.text('Nom'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'A');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Deux caractères au minimum.'), findsOneWidget);
    expect(harness.api.calls.where((c) => c.method == 'PATCH'), isEmpty);
  });

  testWidgets('le téléphone passe par la preuve d’identité puis est rejoué', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      RouteName.accountProfile,
      _Backend().handle,
    );
    await tester.tap(find.text('Téléphone'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '+33 6 12 34 56 78');
    await tester.tap(find.text('Enregistrer'));
    await _proveWith(tester);
    final puts = harness.api.calls.where((c) => c.method == 'PUT').toList();
    expect(puts, hasLength(2));
    expect(puts.last.body, {'phone': '+33 6 12 34 56 78'});
    expect(
      harness.api.calls.any((c) => c.path == '/auth/reauthentication'),
      isTrue,
    );
  });

  testWidgets('la sécurité signale les échecs et l’état de la 2FA', (
    tester,
  ) async {
    await _open(tester, RouteName.accountSecurity, _Backend().handle);
    expect(
      find.textContaining('2 tentative(s) de connexion échouée(s)'),
      findsOneWidget,
    );
    expect(find.text('Désactivée'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('jeanne@gmail.com'), findsOneWidget);
  });

  testWidgets('activation 2FA : clé, confirmation puis codes de secours', (
    tester,
  ) async {
    final backend = _Backend();
    final harness = await _open(
      tester,
      RouteName.accountTwoFactor,
      backend.handle,
    );
    await tester.tap(find.text('Activer'));
    await _proveWith(tester);
    expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);
    await tester.tap(find.text('Saisir le code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '123456');
    await tester.tap(find.text('Activer').last);
    await tester.pumpAndSettle();
    final confirmation = harness.api.calls.singleWhere(
      (c) => c.path == '/me/two-factor/confirmation',
    );
    expect(confirmation.body, {'code': '123456'});
    expect(find.text('AAAA-1111'), findsOneWidget);
    expect(find.text('J’ai noté mes codes'), findsOneWidget);
    await tester.tap(find.text('J’ai noté mes codes'));
    await tester.pumpAndSettle();
    expect(find.text('AAAA-1111'), findsNothing);
    expect(find.text('Activée'), findsOneWidget);
  });

  testWidgets('les appareils : le courant est protégé, un autre se révoque', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      RouteName.accountDevices,
      _Backend().handle,
    );
    expect(find.text('Cet appareil'), findsOneWidget);
    await tester.tap(find.text('iPhone de Jeanne'));
    await tester.pumpAndSettle();
    expect(find.text('Déconnecter cet appareil ?'), findsNothing);
    await tester.tap(find.text('Pixel de Jeanne'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Déconnecter'));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls.any(
        (c) => c.method == 'DELETE' && c.path == '/me/devices/$_otherDevice',
      ),
      isTrue,
    );
    expect(find.text('Pixel de Jeanne'), findsNothing);
  });

  testWidgets('déconnecter les autres appareils exige la preuve', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      RouteName.accountDevices,
      _Backend().handle,
    );
    await tester.tap(find.text('Déconnecter les autres appareils'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tout déconnecter'));
    await _proveWith(tester);
    final deletes = harness.api.calls
        .where((c) => c.method == 'DELETE' && c.path == '/me/devices')
        .toList();
    expect(deletes, hasLength(2));
  });

  testWidgets('une demande de données est créée avec son type', (tester) async {
    final harness = await _open(
      tester,
      RouteName.accountPrivacy,
      _Backend().handle,
    );
    expect(find.text('Accès à mes données'), findsOneWidget);
    await tester.tap(find.text('Nouvelle demande'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rectification'));
    await tester.pumpAndSettle();
    final post = harness.api.calls.singleWhere(
      (c) => c.method == 'POST' && c.path == '/privacy/requests',
    );
    expect(post.body, {'kind': 'rectification'});
    expect(find.text('Rectification'), findsOneWidget);
  });

  testWidgets('l’export disponible est téléchargé après la preuve', (
    tester,
  ) async {
    final backend = _Backend()..proven = true;
    final harness = await _open(
      tester,
      RouteName.accountPrivacy,
      (call) => call.method == 'DOWNLOAD'
          ? Uint8List.fromList('{"request":{}}'.codeUnits)
          : backend.handle(call),
    );
    await tester.tap(find.text('Accès à mes données'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Télécharger mes données'));
    await tester.pumpAndSettle();
    expect(harness.sharer.shared, hasLength(1));
    expect(
      harness.sharer.shared.single.fileName,
      'export-donnees-personnelles.json',
    );
  });

  testWidgets('supprimer le compte confirme, prouve puis déconnecte', (
    tester,
  ) async {
    final backend = _Backend()..proven = true;
    final harness = await _open(
      tester,
      RouteName.accountPrivacy,
      backend.handle,
    );
    await tester.ensureVisible(find.text('Supprimer mon compte').last);
    await tester.tap(find.text('Supprimer mon compte').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer mon compte').last);
    await tester.pumpAndSettle();
    expect(
      harness.api.calls.any((c) => c.method == 'DELETE' && c.path == '/me'),
      isTrue,
    );
    expect(find.text('Connexion requise'), findsOneWidget);
  });

  for (final route in [
    RouteName.accountProfile,
    RouteName.accountSecurity,
    RouteName.accountDevices,
    RouteName.accountPrivacy,
    RouteName.accountDisplay,
    RouteName.accountHelp,
    RouteName.accountNotificationPrefs,
  ]) {
    testWidgets('aucun débordement à 320 px, texte agrandi : $route', (
      tester,
    ) async {
      await _open(
        tester,
        route,
        _Backend().handle,
        size: const Size(320, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
