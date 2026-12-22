import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/page_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/incidents/incidents_route_names.dart';
import 'package:eguardimmo/features/agency/incidents/incidents_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'incidents_api.dart';
import 'incidents_fixtures.dart';

export 'incidents_api.dart';
export 'incidents_fixtures.dart';

const listRoute = IncidentRoutes.list;
const detailRoute = IncidentRoutes.detail;
const formRoute = IncidentRoutes.form;

Route<Object?>? _incidentRoute(RouteSettings settings) {
  final page = incidentsPage(settings.name, settings.arguments);
  return page == null ? null : slideInRoute(page, settings);
}

Future<(Harness, IncidentsApi)> openIncidents(
  WidgetTester tester,
  String route, {
  Object? arguments,
  IncidentsApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  final api = server ?? IncidentsApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    now: monday,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
    extraRoute: _incidentRoute,
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  app.router.go(route, arguments: arguments ?? const ResourceArgs(''));
  await tester.pumpAndSettle();
  return (app, api);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RecordedCall> callsOf(Harness app, String method) =>
    app.api.calls.where((c) => c.method == method).toList();

const homeRoute = RouteName.agencyHome;
