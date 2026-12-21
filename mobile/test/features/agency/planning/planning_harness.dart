import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'planning_api.dart';
import 'planning_fixtures.dart';

Future<(Harness, PlanningApi)> openPlanning(
  WidgetTester tester,
  String route, {
  Object? arguments,
  PlanningApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  final api = server ?? PlanningApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    now: monday,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  app.router.go(route, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, api);
}

AppClock fixedClock() => AppClock(read: () => monday);

const agendaRoute = RouteName.agencyPlanningHome;

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RecordedCall> callsOf(Harness app, String method) =>
    app.api.calls.where((c) => c.method == method).toList();
