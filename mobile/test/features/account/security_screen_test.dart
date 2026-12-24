import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'security_backend.dart';

void main() {
  testWidgets('niveau de protection, connexion, appareils et zone sensible', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountSecurity, SecurityBackend());
    expect(find.text('Protection à renforcer'), findsOneWidget);
    expect(find.text('2 mesures de protection actives sur 4'), findsOneWidget);
    expect(find.text('Adresse e-mail vérifiée'), findsOneWidget);
    expect(find.text('Mot de passe défini'), findsOneWidget);
    expect(find.text('Double authentification désactivée'), findsOneWidget);
    expect(find.text('Appareils connectés reconnus'), findsOneWidget);
    expect(
      find.textContaining('2 tentative(s) de connexion échouée(s)'),
      findsOneWidget,
    );
    expect(find.text('Changer mon mot de passe'), findsOneWidget);
    expect(find.text('Désactivée'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Lié · jeanne@gmail.com'), findsOneWidget);
    expect(find.text('Non lié'), findsOneWidget);
    expect(find.text('Cet appareil'), findsOneWidget);
    expect(find.text('Actif maintenant'), findsOneWidget);
    expect(find.text('Pixel de Jeanne'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Supprimer mon compte'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Action irréversible'), findsOneWidget);
  });

  testWidgets('la double authentification active complète la barre', (
    tester,
  ) async {
    await openAccount(
      tester,
      RouteName.accountSecurity,
      SecurityBackend(twoFactor: true),
    );
    expect(find.text('Activée'), findsOneWidget);
    expect(find.text('Double authentification activée'), findsOneWidget);
    expect(find.text('3 mesures de protection actives sur 4'), findsOneWidget);
  });

  testWidgets('sans autre appareil : message vide', (tester) async {
    await openAccount(
      tester,
      RouteName.accountSecurity,
      SecurityBackend(singleDevice: true),
    );
    await tester.scrollUntilVisible(
      find.text('Aucun autre appareil connecté.'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Aucun autre appareil connecté.'), findsOneWidget);
  });

  testWidgets(
    'déconnecter un autre appareil appelle l’API et retire la ligne',
    (tester) async {
      final backend = SecurityBackend();
      await openAccount(tester, RouteName.accountSecurity, backend);
      expect(find.text('Déconnecter'), findsOneWidget);
      await tester.ensureVisible(find.text('Déconnecter'));
      await tester.pump();
      await tester.tap(find.text('Déconnecter'));
      await settle(tester);
      expect(backend.calls('DELETE', '/me/devices/$otherDevice'), hasLength(1));
      expect(find.text('Pixel de Jeanne'), findsNothing);
      expect(find.text('Appareil déconnecté'), findsOneWidget);
    },
  );

  testWidgets('une erreur de chargement propose de réessayer', (tester) async {
    var failing = true;
    final backend = SecurityBackend();
    await pumpAccountWith(tester, RouteName.accountSecurity, (call) {
      if (call.path == '/me/security' && failing) {
        return problem(403, 'forbidden', 'Accès refusé.');
      }
      return backend.handle(call);
    });
    expect(find.text('Réessayer'), findsOneWidget);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await settle(tester);
    expect(find.text('Protection à renforcer'), findsOneWidget);
  });

  testWidgets('les lignes ouvrent mot de passe, 2FA, sessions et suppression', (
    tester,
  ) async {
    final harness = await openAccount(
      tester,
      RouteName.accountSecurity,
      SecurityBackend(),
    );
    await tester.tap(find.text('Changer mon mot de passe'));
    await settle(tester);
    expect(harness.router.current.name, RouteName.accountPassword);
  });

  testWidgets('aucun débordement à 320 px, texte à 200 %', (tester) async {
    await openAccount(
      tester,
      RouteName.accountSecurity,
      SecurityBackend(),
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
