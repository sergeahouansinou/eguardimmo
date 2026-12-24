import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import 'security_backend.dart';

Future<void> _tapText(
  WidgetTester tester,
  String label, {
  int index = 0,
}) async {
  final target = find.text(label).at(index);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await settle(tester);
}

Future<void> _send(WidgetTester tester, String password) async {
  if (password.isNotEmpty) await typeInto(tester, fieldAt(0), password);
  await tester.tap(find.text('Envoyer la demande'));
  await settle(tester);
}

void main() {
  testWidgets('consentements, droits, demandes et note de délai', (
    tester,
  ) async {
    await openAccount(tester, RouteName.accountPrivacy, SecurityBackend());
    for (final text in [
      'Consentements',
      'Actualités et offres eGuardImmo',
      'Conseils et nouveautés par e-mail',
      'Mesure d’audience anonyme',
      'Annonces personnalisées',
      'Mes droits sur mes données',
      'Exporter mes données',
      'Archive de vos informations, sous 1 mois',
      'Rectifier mes informations',
      'Nom, téléphone, adresse',
      'Limiter ou refuser un traitement',
      'Restriction, opposition',
      'Supprimer mon compte',
      'Suppression et effacement des données',
      'Mes demandes',
      'Accès',
      'Reçue le 1 oct. 2026',
      'Terminée',
      'Archive disponible jusqu’au 19 nov. 2026',
      'Télécharger l’archive',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(
      find.textContaining('Trois demandes par jour au maximum.'),
      findsOneWidget,
    );
  });

  testWidgets('sans demande, la section « Mes demandes » disparaît', (
    tester,
  ) async {
    await openAccount(
      tester,
      RouteName.accountPrivacy,
      SecurityBackend(noRequests: true),
    );
    expect(find.text('Mes demandes'), findsNothing);
    expect(find.text('Consentements'), findsOneWidget);
  });

  testWidgets('le consentement marketing passe par les préférences', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPrivacy, backend);
    await _tapText(tester, 'Actualités et offres eGuardImmo');
    final put = backend.calls('PUT', '/notifications/preferences').single;
    expect(put.body, {
      'preferences': [
        {'type': 'account.marketing', 'channel': 'email', 'enabled': true},
      ],
    });
    expect(find.text('Consentement enregistré'), findsOneWidget);
  });

  testWidgets('les consentements locaux s’enregistrent puis se retirent', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPrivacy, backend);
    await _tapText(tester, 'Mesure d’audience anonyme');
    expect(find.text('Consentement enregistré'), findsOneWidget);
    expect(backend.calls('PUT', '/notifications/preferences'), isEmpty);
    await tester.pump(const Duration(seconds: 4));
    await _tapText(tester, 'Mesure d’audience anonyme');
    expect(find.text('Consentement retiré'), findsOneWidget);
  });

  testWidgets('exporter : mot de passe exigé, preuve puis demande', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPrivacy, backend);
    await _tapText(tester, 'Exporter mes données');
    expect(
      find.text(
        'Pour votre sécurité, confirmez votre mot de passe avant d’envoyer la demande.',
      ),
      findsOneWidget,
    );
    await _send(tester, '');
    expect(
      find.text('Saisissez votre mot de passe pour continuer.'),
      findsOneWidget,
    );
    expect(backend.calls('POST', '/privacy/requests'), isEmpty);

    await _send(tester, goodPassword);
    expect(backend.calls('POST', '/auth/reauthentication').single.body, {
      'password': goodPassword,
    });
    expect(backend.calls('POST', '/privacy/requests').single.body, {
      'kind': 'portability',
    });
    expect(find.text('Demande envoyée'), findsOneWidget);
    expect(find.text('Rectification'), findsOneWidget);
  });

  testWidgets('un mot de passe faux reste dans la feuille, rien n’est créé', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPrivacy, backend);
    await _tapText(tester, 'Exporter mes données');
    await _send(tester, 'mauvais');
    expect(find.text('Mot de passe incorrect.'), findsOneWidget);
    expect(backend.calls('POST', '/privacy/requests'), isEmpty);
    expect(find.text('Envoyer la demande'), findsOneWidget);
  });

  testWidgets('limiter ou refuser : opposition choisie dans la feuille', (
    tester,
  ) async {
    final backend = SecurityBackend();
    await openAccount(tester, RouteName.accountPrivacy, backend);
    await _tapText(tester, 'Limiter ou refuser un traitement');
    expect(find.text('Restriction'), findsOneWidget);
    await tester.tap(find.text('Opposition'));
    await tester.pump();
    await _send(tester, goodPassword);
    expect(backend.calls('POST', '/privacy/requests').single.body, {
      'kind': 'objection',
    });
    expect(find.text('Demande envoyée'), findsOneWidget);
  });

  testWidgets('avec la 2FA, l’export demande un code puis rejoue la demande', (
    tester,
  ) async {
    final backend = SecurityBackend(twoFactor: true);
    await openAccount(tester, RouteName.accountPrivacy, backend);
    await _tapText(tester, 'Exporter mes données');
    await _send(tester, goodPassword);
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    expect(backend.calls('POST', '/auth/reauthentication'), isEmpty);
    await typeInto(tester, fieldAt(1), goodCode);
    await tester.tap(find.text('Confirmer'));
    await settle(tester);
    expect(backend.calls('POST', '/privacy/requests'), hasLength(2));
    expect(find.text('Demande envoyée'), findsOneWidget);
  });

  testWidgets('télécharger l’archive : preuve puis partage du fichier', (
    tester,
  ) async {
    final backend = SecurityBackend();
    final harness = await openAccount(
      tester,
      RouteName.accountPrivacy,
      backend,
    );
    await _tapText(tester, 'Télécharger l’archive');
    expect(find.text('Confirmez votre identité'), findsOneWidget);
    await typeInto(tester, fieldAt(0), goodPassword);
    await tester.tap(find.text('Confirmer'));
    await settle(tester);
    expect(harness.sharer.shared, hasLength(1));
    expect(
      harness.sharer.shared.single.fileName,
      'export-donnees-personnelles.json',
    );
    expect(find.text('Archive téléchargée'), findsOneWidget);
  });

  testWidgets('rectifier et supprimer ouvrent leurs écrans', (tester) async {
    final harness = await openAccount(
      tester,
      RouteName.accountPrivacy,
      SecurityBackend(),
    );
    await _tapText(tester, 'Rectifier mes informations');
    expect(harness.router.current.name, RouteName.accountProfileEdit);
    harness.router.pop();
    await settle(tester);
    await _tapText(tester, 'Supprimer mon compte');
    expect(harness.router.current.name, RouteName.accountDeletion);
  });

  testWidgets('erreur de chargement : réessayer', (tester) async {
    var failing = true;
    final backend = SecurityBackend();
    await pumpAccountWith(tester, RouteName.accountPrivacy, (call) {
      if (call.path == '/privacy/requests' && failing) {
        return problem(403, 'forbidden', 'Accès refusé.');
      }
      return backend.handle(call);
    });
    await settle(tester);
    failing = false;
    await tester.tap(find.text('Réessayer'));
    await settle(tester);
    expect(find.text('Mes demandes'), findsOneWidget);
  });

  testWidgets('aucun débordement à 320 px, texte à 200 %', (tester) async {
    await openAccount(
      tester,
      RouteName.accountPrivacy,
      SecurityBackend(),
      size: const Size(320, 640),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
  });
}
