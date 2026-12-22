import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/notifications/models/app_notification.dart';
import 'package:eguardimmo/features/notifications/models/notification_groups.dart';
import 'package:eguardimmo/features/notifications/notification_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/profile_harness.dart';

const _firstId = '0193e000-0000-7000-8000-000000000001';

Object? _api(RecordedCall call) {
  switch ((call.method, call.path)) {
    case ('GET', '/notifications'):
      return call.query?['cursor'] == 'c2'
          ? apiFixture('notifications/list_page2')
          : apiFixture('notifications/list');
    case ('GET', '/notifications/unread-count'):
      return {
        'data': {'unread': 1},
      };
    case ('POST', '/notifications/$_firstId/read'):
      return apiFixture('notifications/read');
    case ('POST', '/notifications/read-all'):
      return {
        'data': {'updated': 2},
      };
    case ('GET', '/notifications/preferences'):
      return apiFixture('notifications/preferences');
    case ('PUT', '/notifications/preferences'):
      return apiFixture('notifications/preferences');
  }
  return null;
}

Future<Harness> _open(
  WidgetTester tester, {
  FakeHandler handler = _api,
  String location = RouteName.notifications,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpAsProfile(
  tester,
  profile: TestProfile.agency,
  location: location,
  handler: handler,
  size: size,
  textScale: textScale,
);

Finder _switch(String label) => find.bySemanticsLabel(label);

void main() {
  group('groupement par jour', () {
    AppNotification at(String id, DateTime when) => AppNotification(
      id: id,
      type: 'rent.overdue',
      tone: NotificationTone.warning,
      title: id,
      detail: null,
      unread: false,
      href: null,
      organizationId: null,
      createdAt: when,
      readAt: null,
    );

    test('Aujourd’hui, Hier, Cette semaine, Plus ancien, dans l’ordre', () {
      final now = DateTime(2026, 11, 15, 12);
      final rows = NotificationGroups.of([
        at('a', DateTime(2026, 11, 15, 9)),
        at('b', DateTime(2026, 11, 14, 20)),
        at('c', DateTime(2026, 11, 10, 8)),
        at('d', DateTime(2026, 9, 1, 8)),
      ], now);
      expect(
        [for (final row in rows.whereType<NotificationHeading>()) row.label],
        ['Aujourd’hui', 'Hier', 'Cette semaine', 'Plus ancien'],
      );
      expect(rows.whereType<NotificationEntry>(), hasLength(4));
    });
  });

  group('notifications (39)', () {
    testWidgets('liste groupée, compteur de non lues et suite', (tester) async {
      final harness = await _open(tester);
      expect(find.text('Aujourd’hui'), findsOneWidget);
      expect(find.text('Hier'), findsOneWidget);
      expect(
        find.text('Nouvelle intervention : fuite sous l’évier'),
        findsOneWidget,
      );
      expect(find.text('1 non lue'), findsOneWidget);
      expect(find.text('Tout lire'), findsOneWidget);

      await tester.ensureVisible(find.text('Afficher plus'));
      await tester.tap(find.text('Afficher plus'));
      await tester.pumpAndSettle();
      expect(find.text('Nouveau message de Awa Koné'), findsOneWidget);
      expect(
        harness.api.calls.any(
          (call) =>
              call.path == '/notifications' && call.query?['cursor'] == 'c2',
        ),
        isTrue,
      );
    });

    testWidgets('toucher une alerte non lue la marque lue et ouvre le détail', (
      tester,
    ) async {
      final harness = await _open(tester);
      await tester.tap(find.text('Nouvelle intervention : fuite sous l’évier'));
      await tester.pumpAndSettle();
      expect(
        harness.api.calls.any(
          (call) =>
              call.method == 'POST' &&
              call.path == '/notifications/$_firstId/read',
        ),
        isTrue,
      );
      expect(find.text('Appartement 12, résidence Les Tilleuls'), findsWidgets);
      expect(find.text('Fermer'), findsOneWidget);
      expect(find.text('Ouvrir'), findsOneWidget);
    });

    testWidgets('« Ouvrir » suit le lien connu de l’application', (
      tester,
    ) async {
      final harness = await _open(tester);
      await tester.tap(find.text('Nouvelle intervention : fuite sous l’évier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ouvrir'));
      await tester.pumpAndSettle();
      expect(harness.router.current.name, contains('interventions'));
    });

    testWidgets('une alerte déjà lue n’est pas relue et « Fermer » referme', (
      tester,
    ) async {
      final harness = await _open(tester);
      await tester.tap(find.text('Loyer reçu'));
      await tester.pumpAndSettle();
      expect(find.text('Fermer'), findsOneWidget);
      expect(
        harness.api.calls.where((call) => call.path.endsWith('/read')),
        isEmpty,
      );
      await tester.tap(find.text('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('Fermer'), findsNothing);
      expect(harness.router.current.name, RouteName.notifications);
    });

    testWidgets('« Tout lire » envoie la requête, recharge et le dit', (
      tester,
    ) async {
      final harness = await _open(tester);
      await tester.tap(find.text('Tout lire'));
      await tester.pumpAndSettle();
      expect(
        harness.api.calls.any((call) => call.path == '/notifications/read-all'),
        isTrue,
      );
      expect(find.text('Toutes les notifications sont lues'), findsOneWidget);
    });

    testWidgets('filtre « Non lues » : requête avec unread=1', (tester) async {
      final harness = await _open(tester);
      await tester.tap(find.text('Toutes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Non lues').last);
      await tester.pumpAndSettle();
      expect(
        harness.api.calls.any(
          (call) =>
              call.path == '/notifications' && call.query?['unread'] == '1',
        ),
        isTrue,
      );
    });

    testWidgets('liste vide : message d’accueil', (tester) async {
      await _open(
        tester,
        handler: (call) => call.path == '/notifications'
            ? {
                'data': <Object?>[],
                'meta': {'has_more': false, 'next_cursor': null},
              }
            : call.path == '/notifications/unread-count'
            ? {
                'data': {'unread': 0},
              }
            : _api(call),
      );
      expect(find.text('Aucune notification'), findsOneWidget);
      expect(find.text('Tout est lu'), findsOneWidget);
    });

    testWidgets('panne serveur : message et reprise', (tester) async {
      var down = true;
      await _open(
        tester,
        handler: (call) => call.path == '/notifications' && down
            ? problem(503, 'service_unavailable', 'Service indisponible.')
            : _api(call),
      );
      expect(find.text('Réessayer'), findsOneWidget);
      down = false;
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(find.text('Loyer reçu'), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(375, 812), 2.0),
      (const Size(320, 640), 2.0),
    ]) {
      testWidgets(
        '${size.width.toInt()} px, texte x$scale : sans débordement',
        (tester) async {
          await _open(tester, size: size, textScale: scale);
          expect(tester.takeException(), isNull);
          expect(find.text('Loyer reçu'), findsOneWidget);
        },
      );
    }
  });

  group('préférences (40)', () {
    testWidgets('groupes réels, résumé des types et canaux obligatoires', (
      tester,
    ) async {
      await _open(tester, location: RouteName.accountNotificationPrefs);
      expect(find.text('Finances'), findsOneWidget);
      expect(find.text('Loyer en retard · Paiement annulé'), findsOneWidget);
      expect(find.text('Conformité'), findsOneWidget);
      expect(find.text('Messagerie'), findsOneWidget);
      expect(find.text('Tout est à jour'), findsOneWidget);
      expect(_switch('Conformité · Application, obligatoire'), findsOneWidget);
    });

    testWidgets(
      'basculer un canal ne part qu’à « Enregistrer », en une requête',
      (tester) async {
        final harness = await _open(
          tester,
          location: RouteName.accountNotificationPrefs,
        );
        await tester.tap(_switch('Finances · Mobile'));
        await tester.pumpAndSettle();
        expect(find.text('Modifications non enregistrées'), findsOneWidget);
        expect(
          harness.api.calls.where((call) => call.method == 'PUT'),
          isEmpty,
        );

        await tester.tap(find.text('Enregistrer'));
        await tester.pumpAndSettle();
        final put = harness.api.calls.singleWhere(
          (call) => call.method == 'PUT',
        );
        expect(put.body, {
          'preferences': [
            {'type': 'rent.overdue', 'channel': 'push', 'enabled': true},
          ],
        });
        expect(find.text('Préférences enregistrées'), findsOneWidget);
        expect(find.text('Tout est à jour'), findsOneWidget);
      },
    );

    testWidgets('un canal obligatoire ne se bascule pas', (tester) async {
      final harness = await _open(
        tester,
        location: RouteName.accountNotificationPrefs,
      );
      await tester.tap(_switch('Conformité · Application, obligatoire'));
      await tester.pumpAndSettle();
      expect(find.text('Tout est à jour'), findsOneWidget);
      expect(harness.api.calls.where((call) => call.method == 'PUT'), isEmpty);
    });

    testWidgets('un refus du serveur garde les modifications et le dit', (
      tester,
    ) async {
      await _open(
        tester,
        location: RouteName.accountNotificationPrefs,
        handler: (call) => call.method == 'PUT'
            ? problem(
                422,
                'notification_channel_mandatory',
                'Ce canal est obligatoire.',
              )
            : _api(call),
      );
      await tester.tap(_switch('Messagerie · E-mail'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Enregistrer'));
      await tester.pumpAndSettle();
      expect(find.text('Ce canal est obligatoire.'), findsOneWidget);
      expect(find.text('Modifications non enregistrées'), findsOneWidget);
    });

    testWidgets('320 px, texte x2 : sans débordement', (tester) async {
      await _open(
        tester,
        location: RouteName.accountNotificationPrefs,
        size: const Size(320, 640),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Finances'), findsOneWidget);
    });
  });

  test('les liens relatifs connus sont convertis, les autres refusés', () {
    expect(
      NotificationLinks.resolve('/finances/impayes')?.name,
      RouteName.agencyUnpaid,
    );
    expect(NotificationLinks.resolve('https://exemple.fr/x'), isNull);
    expect(NotificationLinks.resolve('//exemple.fr/x'), isNull);
    expect(NotificationLinks.resolve('/inconnu/12'), isNull);
    expect(NotificationLinks.resolve(null), isNull);
    expect(NotificationLinks.resolve('/interventions/../../etc'), isNull);
  });

  test(
    'le lien de la demande professionnelle ouvre le suivi de la demande',
    () {
      expect(
        NotificationLinks.resolve('/compte/demande-professionnelle')?.name,
        RouteName.proRequest,
      );
    },
  );

  test('transfert de propriété, signature de bail et invitations', () {
    expect(
      NotificationLinks.resolve('/transfert-propriete')?.name,
      RouteName.ownershipTransfer,
    );
    expect(
      NotificationLinks.resolve('/signature-bail')?.name,
      RouteName.leaseSignature,
    );
    expect(
      NotificationLinks.resolve('/invitations')?.name,
      RouteName.invitations,
    );
  });
}
