import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'security_backend.dart';

Future<void> _tapText(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pump();
  await tester.tap(find.text(label));
  await settle(tester);
}

void main() {
  testWidgets('liste les sessions avec dates, badge et actions', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountDevices, SecurityBackend());
    expect(
      find.textContaining('Ces appareils sont connectés à votre compte.'),
      findsOneWidget,
    );
    expect(find.text('iPhone de Jeanne'), findsOneWidget);
    expect(find.text('Cet appareil'), findsOneWidget);
    expect(find.text('Actif maintenant'), findsOneWidget);
    expect(find.text('Pixel de Jeanne'), findsOneWidget);
    expect(find.text('Jamais utilisé'), findsOneWidget);
    expect(find.text('Connecté le'), findsNWidgets(2));
    expect(find.text('1 nov. 2026'), findsOneWidget);
    expect(find.text('Session valable jusqu’au'), findsNWidgets(2));
    expect(find.text('Déconnecter cet appareil'), findsOneWidget);
    expect(find.text('Déconnecter tous les autres appareils'), findsOneWidget);
  });

  testWidgets('déconnecter un appareil le retire et affiche l’état vide', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountDevices, backend);
    await _tapText(tester, 'Déconnecter cet appareil');
    expect(backend.calls('DELETE', '/me/devices/$otherDevice'), hasLength(1));
    expect(find.text('Appareil déconnecté'), findsOneWidget);
    expect(find.text('Pixel de Jeanne'), findsNothing);
    expect(find.text('Aucune autre session active'), findsOneWidget);
    expect(
      find.text('Seul cet appareil est connecté à votre compte.'),
      findsOneWidget,
    );
    expect(find.text('Déconnecter tous les autres appareils'), findsNothing);
  });

  testWidgets('seul cet appareil : état vide et aucun bouton de pied', (
    tester,
  ) async {
    await openAccount(
      tester,
      RouteName.accountDevices,
      SecurityBackend(singleDevice: true),
    );
    expect(find.text('Aucune autre session active'), findsOneWidget);
    expect(find.text('Déconnecter tous les autres appareils'), findsNothing);
    expect(find.text('Cet appareil'), findsOneWidget);
  });

  testWidgets('tout déconnecter : confirmation, preuve puis écriture', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountDevices, backend);
    await _tapText(tester, 'Déconnecter tous les autres appareils');
    expect(find.text('Déconnecter les appareils'), findsOneWidget);
    expect(
      find.text(
        '1 appareil sera déconnecté. Vous resterez connecté sur cet appareil.',
      ),
      findsOneWidget,
    );
    await _tapText(tester, 'Annuler');
    expect(backend.calls('DELETE', '/me/devices'), isEmpty);

    await _tapText(tester, 'Déconnecter tous les autres appareils');
    await _tapText(tester, 'Déconnecter');
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    await typeInto(tester, fieldAt(0), goodPassword);
    await _tapText(tester, 'Confirmer');
    expect(backend.calls('DELETE', '/me/devices'), hasLength(2));
    expect(find.text('Autres appareils déconnectés'), findsOneWidget);
    expect(find.text('Aucune autre session active'), findsOneWidget);
  });

  testWidgets('une preuve fausse ne déconnecte personne', (tester) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountDevices, backend);
    await _tapText(tester, 'Déconnecter tous les autres appareils');
    await _tapText(tester, 'Déconnecter');
    await typeInto(tester, fieldAt(0), 'mauvais');
    await _tapText(tester, 'Confirmer');
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(backend.calls('DELETE', '/me/devices'), hasLength(1));
  });

  testWidgets('erreur de chargement : réessayer', (tester) async {
    var failing = true;
    final backend = SecurityBackend();
    await pumpAccountWith(tester, RouteName.accountDevices, (call) {
      if (call.path == '/me/devices' && failing) {
        return problem(403, 'forbidden', 'Accès refusé.');
      }
      return backend.handle(call);
    });
    await settle(tester);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await settle(tester);
    expect(find.text('iPhone de Jeanne'), findsOneWidget);
  });

  testWidgets('aucun débordement à 320 px, texte à 200 %', (tester) async {
    await openAccount(
      tester,
      RouteName.accountDevices,
      SecurityBackend(),
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
