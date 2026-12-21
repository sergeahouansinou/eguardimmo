import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'agency_people_api.dart';
import 'fakes.dart';
import 'fixtures.dart';
import 'harness.dart';

Future<(Harness, PeopleApi)> openPeople(
  WidgetTester tester, {
  required String path,
  Object? arguments,
  PeopleApi? server,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final api = server ?? PeopleApi();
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
  RouterManager.go(app.router.navigator!, path, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, api);
}

Future<void> tapLabel(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RecordedCall> writesOf(Harness app) =>
    app.api.calls.where((c) => c.method != 'GET').toList();

String get tenantsPath => RouteName.agencyTenantsHome;
