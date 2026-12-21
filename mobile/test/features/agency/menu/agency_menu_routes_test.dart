import 'package:eguardimmo/core/routes/route_error_screen.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/features/agency/menu/agency_menu_registry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';

void main() {
  const domainsWithRoutes = {
    'tenants',
    'properties',
    'maintenance',
    'money',
    'documents',
    'reports',
  };

  test('chaque domaine métier du registre expose au moins une entrée', () {
    final byId = {for (final d in agencyMenuDomains) d.id: d};
    for (final id in domainsWithRoutes) {
      expect(byId[id]?.entries, isNotEmpty, reason: id);
    }
  });

  for (final domain in agencyMenuDomains.where(
    (d) => domainsWithRoutes.contains(d.id),
  )) {
    for (final entry in domain.entries) {
      testWidgets('l’entrée « ${entry.title} » ouvre un écran existant', (
        tester,
      ) async {
        final app = await pumpApp(
          tester,
          handler: (call) => call.path == '/me' || call.path == '/me/profiles'
              ? null
              : problem(404, 'not_found', 'Introuvable.'),
          profiles: [Fixtures.organizationProfile(kind: 'agency')],
        );
        await tester.tap(profileButton('Voyageur'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Agence Rhône Immo'));
        await tester.pumpAndSettle();
        RouterManager.go(app.router.navigator!, entry.route);
        await tester.pumpAndSettle();
        String? top;
        app.router.navigator!.popUntil((route) {
          top = route.settings.name;
          return true;
        });
        expect(top, entry.route);
        expect(find.byType(RouteErrorScreen), findsNothing);
      });
    }
  }
}
