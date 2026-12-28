import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const _tall = Size(390, 2400);

FakeHandler _handler({
  int unread = 3,
  List<Map<String, Object?>>? bookings,
  Object? Function(RecordedCall call)? onSignOut,
}) {
  return (call) {
    if (call.path == '/notifications/unread-count') {
      return {
        'data': {'unread': unread},
      };
    }
    if (call.path == '/marketplace/bookings') {
      return Fixtures.page(bookings ?? [Fixtures.booking()]);
    }
    if (call.path == '/marketplace/favorites') return Fixtures.page([]);
    if (call.method == 'DELETE' && call.path == '/auth/token') {
      return onSignOut?.call(call) ?? <String, Object?>{};
    }
    return null;
  };
}

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler? handler,
  List<Map<String, Object?>>? profiles,
  Size size = _tall,
  double textScale = 1,
  bool signedIn = true,
}) => pumpApp(
  tester,
  handler: handler ?? _handler(),
  location: RouteName.account,
  size: size,
  textScale: textScale,
  profiles: profiles,
  signedIn: signedIn,
);

Future<void> _tap(WidgetTester tester, String label) async {
  final row = find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}(,|\$)'));
  await tester.ensureVisible(row.first);
  await tester.tap(row.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('le titre « Compte » reste hors du défilement', (tester) async {
    await _open(tester);
    expect(
      find.ancestor(of: find.text('Compte'), matching: find.byType(ListView)),
      findsNothing,
    );
  });

  testWidgets('profil, groupes et libellés de la maquette', (tester) async {
    await _open(tester);
    expect(find.text('Compte'), findsWidgets);
    expect(find.text('jeanne@exemple.fr'), findsOneWidget);
    for (final title in [
      'Mon espace',
      'Mes activités',
      'Notifications',
      'Espace professionnel',
      'Support et sécurité',
    ]) {
      expect(find.text(title), findsOneWidget, reason: title);
    }
    for (final label in [
      'Mon profil',
      'Messages',
      'Mes favoris',
      'Mes invitations',
      'Historique des réservations',
      'Historique des visites',
      'Paiements',
      'Préférences',
      'Changer d’espace',
      'Devenir Pro',
      'Service client',
      'Changer mon mot de passe',
      'Paramètres',
      'À propos de nous',
      'Déconnexion',
      'Supprimer mon compte',
    ]) {
      await tester.ensureVisible(find.text(label).first);
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('Pro'), findsOneWidget);
  });

  testWidgets('compteurs réels : notifications non lues et « N à payer »', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('3'), findsWidgets);
    expect(find.text('1 à payer'), findsOneWidget);
  });

  testWidgets('sans source ni donnée : aucune pastille inventée', (
    tester,
  ) async {
    await _open(
      tester,
      handler: _handler(
        unread: 0,
        bookings: [Fixtures.booking(status: 'confirmed')],
      ),
    );
    expect(
      find.textContaining(RegExp(r'^\d+ à payer'), findRichText: true),
      findsNothing,
    );
    expect(find.bySemanticsLabel('Mes notifications'), findsOneWidget);
  });

  testWidgets('« Accéder à mon agence » seulement avec un profil agence', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Accéder à mon agence'), findsNothing);
  });

  testWidgets('profil agence : « Accéder à mon agence » ouvre son espace', (
    tester,
  ) async {
    final app = await _open(
      tester,
      profiles: [Fixtures.organizationProfile(kind: 'agency')],
    );
    await _tap(tester, 'Accéder à mon agence');
    expect(app.router.current.name, RouteName.agencyHome);
  });

  group('navigation', () {
    for (final (label, route) in [
      ('Mon profil', RouteName.accountProfile),
      ('Mes favoris', RouteName.favorites),
      ('Mes notifications', RouteName.notifications),
      ('Préférences', RouteName.accountNotificationPrefs),
      ('Changer mon mot de passe', RouteName.accountPassword),
      ('Paramètres', RouteName.accountSettings),
      ('À propos de nous', RouteName.accountAbout),
      ('Supprimer mon compte', RouteName.accountDeletion),
      ('Historique des réservations', RouteName.accountBookingHistory),
      ('Réservations à payer', RouteName.accountBookingsToPay),
    ]) {
      testWidgets('« $label » ouvre $route', (tester) async {
        final app = await _open(tester);
        await _tap(tester, label);
        expect(app.router.current.name, route);
      });
    }
  });

  testWidgets('« Changer d’espace » ouvre la feuille des profils', (
    tester,
  ) async {
    await _open(tester);
    await _tap(tester, 'Changer d’espace');
    expect(find.text('Changer de profil'), findsWidgets);
  });

  group('déconnexion', () {
    testWidgets('« Non » referme le dialogue sans rien révoquer', (
      tester,
    ) async {
      final app = await _open(tester);
      await _tap(tester, 'Déconnexion');
      expect(find.text('Attention'), findsOneWidget);
      expect(
        find.text(
          'Vous êtes sur le point de vous déconnecter, voulez-vous continuer ?',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Non'));
      await tester.pumpAndSettle();
      expect(find.text('Attention'), findsNothing);
      expect(app.tokens.token, isNotNull);
      expect(
        app.api.calls.where(
          (c) => c.method == 'DELETE' && c.path == '/auth/token',
        ),
        isEmpty,
      );
    });

    testWidgets('« Oui, continuer » révoque la session et efface le jeton', (
      tester,
    ) async {
      final app = await _open(tester);
      await _tap(tester, 'Déconnexion');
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

    testWidgets('révocation non confirmée : jeton effacé et avertissement', (
      tester,
    ) async {
      final app = await _open(
        tester,
        handler: (call) =>
            call.method == 'DELETE' ? networkFailure() : _handler()(call),
      );
      await _tap(tester, 'Déconnexion');
      await tester.tap(find.text('Oui, continuer'));
      await tester.pumpAndSettle();
      expect(app.tokens.token, isNull);
      expect(
        find.textContaining(
          'révocation de la session n’a pas pu être confirmée',
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets('e-mail non vérifié : avertissement conservé', (tester) async {
    await _open(
      tester,
      handler: (call) =>
          call.path == '/me' ? Fixtures.me(verifiedAt: null) : _handler()(call),
    );
    expect(
      find.textContaining('Confirmez votre adresse e-mail'),
      findsOneWidget,
    );
  });

  testWidgets('déconnecté : invitation à se connecter', (tester) async {
    await _open(tester, signedIn: false);
    expect(find.text('Connexion requise'), findsOneWidget);
  });

  testWidgets('la version vient de la configuration', (tester) async {
    await _open(tester);
    await tester.ensureVisible(find.textContaining(RegExp(r'^v\d')));
    expect(find.textContaining(RegExp(r'^v\d')), findsOneWidget);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await _open(tester, size: const Size(320, 2400), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
