import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/wheel.dart';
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

Finder selectField(String label) => find.byWidgetPredicate(
  (w) => w is PlancheSelectField && w.semanticLabel == label,
);

Future<void> openChoice(WidgetTester tester, String label) async {
  await tester.ensureVisible(selectField(label));
  await tester.tap(selectField(label));
  await tester.pumpAndSettle();
}

Future<void> pickChoice(
  WidgetTester tester,
  String label,
  String option,
) async {
  await openChoice(tester, label);
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> pickDay(WidgetTester tester, String label, DateTime day) async {
  await openChoice(tester, label);
  await pickOnWheel(tester, day);
}

Future<void> pickTime(
  WidgetTester tester,
  String label,
  int hour,
  int minute,
) => pickDay(tester, label, DateTime(2000, 1, 1, hour, minute));

List<RecordedCall> callsOf(Harness app, String method) =>
    app.api.calls.where((c) => c.method == method).toList();
