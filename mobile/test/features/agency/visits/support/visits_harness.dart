import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/widgets/app_text_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'visits_api.dart';

Future<(Harness, VisitsApi)> openVisits(
  WidgetTester tester, {
  VisitsApi? server,
  String route = RouteName.agencyVisitsHome,
  Object? arguments,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) async {
  final api = server ?? VisitsApi();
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
  RouterManager.go(app.router.navigator!, route, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, api);
}

ResourceArgs visitArgs() => const ResourceArgs(visitId);

Future<void> tapText(WidgetTester tester, String text) async {
  final visible = find.text(text).hitTestable();
  final target = visible.evaluate().isEmpty
      ? find.text(text).first
      : visible.first;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Map<String, Object?> bodyOf(Object? body) => body! as Map<String, Object?>;

Object? fixture(String name) => apiFixture('agency/visits/$name');

Finder fieldOf(String label) => find.descendant(
  of: find.widgetWithText(AppTextField, label),
  matching: find.byType(TextFormField),
);
