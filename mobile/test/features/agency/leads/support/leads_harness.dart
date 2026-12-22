import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'leads_api.dart';

/// Ouvre l'espace agence puis la page demandée, avec le serveur simulé des
/// leads. `arguments` ouvre une fiche (`ResourceArgs`).
Future<(Harness, LeadsApi)> openLeads(
  WidgetTester tester, {
  LeadsApi? server,
  String route = RouteName.agencyLeadsHome,
  Object? arguments,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final api = server ?? LeadsApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  if (arguments == null) {
    RouterManager.go(app.router.navigator!, route);
  } else {
    app.router.go(route, arguments: arguments);
  }
  await tester.pumpAndSettle();
  return (app, api);
}

Future<(Harness, LeadsApi)> openLead(
  WidgetTester tester, {
  LeadsApi? server,
  String id = appLeadId,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) {
  final api = (server ?? LeadsApi())..leadId = id;
  return openLeads(
    tester,
    server: api,
    route: RouteName.agencyLead,
    arguments: ResourceArgs(id),
    size: size,
    textScale: textScale,
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
