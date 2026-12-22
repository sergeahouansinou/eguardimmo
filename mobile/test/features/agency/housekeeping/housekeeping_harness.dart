import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/housekeeping/housekeeping_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'housekeeping_api.dart';
import 'housekeeping_fixtures.dart';

export 'housekeeping_api.dart';
export 'housekeeping_fixtures.dart';

const menageRoute = HousekeepingRoutes.menage;
const entretiensRoute = HousekeepingRoutes.entretiens;
const taskRoute = HousekeepingRoutes.task;
const formRoute = HousekeepingRoutes.form;
const homeRoute = RouteName.agencyHome;

Future<(Harness, HousekeepingApi)> openHousekeeping(
  WidgetTester tester,
  String route, {
  Object? arguments,
  HousekeepingApi? server,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) async {
  final api = server ?? HousekeepingApi();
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
