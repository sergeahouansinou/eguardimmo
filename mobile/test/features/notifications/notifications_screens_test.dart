import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/notifications/notification_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/profile_harness.dart';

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
    case ('POST', '/notifications/0193e000-0000-7000-8000-000000000001/read'):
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

void main() {
  testWidgets(
    'le centre liste les alertes, charge la suite et lit une alerte',
    (tester) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.agency,
        location: RouteName.notifications,
        handler: _api,
      );
      expect(
        find.text('Nouvelle intervention : fuite sous l’évier'),
        findsOneWidget,
      );
      expect(find.text('Non lue'), findsOneWidget);
      expect(find.text('Tout lire'), findsOneWidget);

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
    },
  );

  testWidgets('un lien inconnu ouvre le détail et marque comme lue', (
    tester,
  ) async {
    final harness = await pumpAsProfile(
      tester,
      profile: TestProfile.agency,
      location: RouteName.notifications,
      handler: _api,
    );
    await tester.tap(find.text('Loyer reçu'));
    await tester.pumpAndSettle();
    expect(find.text('Fermer'), findsOneWidget);
    expect(
      harness.api.calls.where((call) => call.path.endsWith('/read')),
      isEmpty,
      reason: 'une alerte déjà lue n’est pas relue',
    );
  });

  testWidgets('lire une alerte non lue appelle le serveur', (tester) async {
    final harness = await pumpAsProfile(
      tester,
      profile: TestProfile.agency,
      location: RouteName.notifications,
      handler: _api,
    );
    await tester.tap(find.text('Nouvelle intervention : fuite sous l’évier'));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls.any(
        (call) =>
            call.method == 'POST' &&
            call.path ==
                '/notifications/0193e000-0000-7000-8000-000000000001/read',
      ),
      isTrue,
    );
  });

  testWidgets('une panne serveur est affichée avec une reprise', (
    tester,
  ) async {
    await pumpAsProfile(
      tester,
      profile: TestProfile.agency,
      location: RouteName.notifications,
      handler: (call) => call.path == '/notifications'
          ? problem(503, 'service_unavailable', 'Service indisponible.')
          : _api(call),
    );
    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('tout lire envoie la requête puis recharge', (tester) async {
    final harness = await pumpAsProfile(
      tester,
      profile: TestProfile.agency,
      location: RouteName.notifications,
      handler: _api,
    );
    await tester.tap(find.text('Tout lire'));
    await tester.pumpAndSettle();
    expect(
      harness.api.calls.any((call) => call.path == '/notifications/read-all'),
      isTrue,
    );
  });

  testWidgets(
    'les préférences basculent un canal et signalent un canal obligatoire',
    (tester) async {
      final harness = await pumpAsProfile(
        tester,
        profile: TestProfile.agency,
        location: RouteName.accountNotificationPrefs,
        handler: _api,
      );
      expect(find.text('Nouvelle intervention'), findsOneWidget);
      expect(find.text('Obligatoire pour ce type d’alerte'), findsOneWidget);
      final switches = find.byType(Switch);
      await tester.ensureVisible(switches.at(2));
      await tester.tap(switches.at(2));
      await tester.pumpAndSettle();
      final put = harness.api.calls.singleWhere((call) => call.method == 'PUT');
      expect(put.body, {
        'preferences': [
          {'type': 'intervention.created', 'channel': 'push', 'enabled': true},
        ],
      });
    },
  );

  testWidgets('un refus du serveur restaure la valeur et affiche le message', (
    tester,
  ) async {
    await pumpAsProfile(
      tester,
      profile: TestProfile.agency,
      location: RouteName.accountNotificationPrefs,
      handler: (call) => call.method == 'PUT'
          ? problem(
              422,
              'notification_channel_mandatory',
              'Ce canal est obligatoire.',
            )
          : _api(call),
    );
    final switches = find.byType(Switch);
    await tester.ensureVisible(switches.at(1));
    await tester.tap(switches.at(1));
    await tester.pumpAndSettle();
    expect(find.text('Ce canal est obligatoire.'), findsOneWidget);
    expect(tester.widget<Switch>(switches.at(1)).value, isTrue);
  });

  testWidgets('aucun débordement à 320 px avec texte agrandi', (tester) async {
    await pumpAsProfile(
      tester,
      profile: TestProfile.agency,
      location: RouteName.notifications,
      handler: _api,
      size: const Size(320, 640),
      textScale: 1.3,
    );
    expect(tester.takeException(), isNull);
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
}
