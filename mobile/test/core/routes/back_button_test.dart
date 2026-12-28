import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/features/agency/campaigns/campaigns_providers.dart';
import 'package:eguardimmo/features/agency/organization/organization_providers.dart';
import 'package:eguardimmo/features/agency/subscription/subscription_providers.dart';
import 'package:eguardimmo/features/agency/team/team_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const _id = '0b9f1c2e-6c4d-4a0e-9f3a-2d8c5b7e1a10';

Finder _wayBack() => find.byWidgetPredicate(
  (widget) =>
      widget is BackButton ||
      widget is CloseButton ||
      (widget is Semantics && widget.properties.label == 'Retour') ||
      (widget is Tooltip &&
          const {'Retour', 'Fermer'}.contains(widget.message)),
);

void main() {
  testWidgets('tout écran empilé offre un retour', (tester) async {
    final app = await pumpApp(
      tester,
      handler: (call) => call.path.startsWith('/me')
          ? null
          : problem(404, 'not_found', 'Introuvable.'),
      extraProviders: [
        ...organizationProviders,
        ...teamProviders,
        ...subscriptionProviders,
        ...campaignsProviders,
      ],
      profiles: [Fixtures.organizationProfile(kind: 'agency')],
    );
    await tester.tap(profileButton('Voyageur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Agence Rhône Immo'));
    await tester.pumpAndSettle();
    tester.takeException();

    final missing = <String>[];
    final refused = <String>[];
    Future<bool> open(String name, Object? arguments) async {
      RouterManager.go(app.router.navigator!, name, arguments: arguments);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      while (tester.takeException() != null) {}
      return app.router.current.name != RouteName.explore;
    }

    final agencyFirst = [...RouterManager.childRoutes]
      ..sort(
        (a, b) => (b.startsWith(RouteName.agencyHome) ? 1 : 0).compareTo(
          a.startsWith(RouteName.agencyHome) ? 1 : 0,
        ),
      );
    for (final name in agencyFirst) {
      if (!await open(name, null) &&
          !await open(name, const ResourceArgs(_id))) {
        refused.add(name);
        continue;
      }
      if (_wayBack().evaluate().isEmpty) missing.add(name);
    }

    expect(missing, isEmpty);
  });
}
