import 'package:eguardimmo/core/routes/page_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/features/agency/contracts/contracts_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'suppliers_api.dart';

export 'suppliers_api.dart';

final today = DateTime(2026, 12, 22, 12);

Route<Object?>? _contractRoute(RouteSettings settings) {
  final page = contractsPage(settings.name, settings.arguments);
  return page == null ? null : slideInRoute(page, settings);
}

Future<(Harness, SuppliersApi)> openSuppliers(
  WidgetTester tester,
  String path, {
  Object? arguments,
  SuppliersApi? server,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) async {
  final api = server ?? SuppliersApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    now: today,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
    extraRoute: _contractRoute,
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(app.router.navigator!, path, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, api);
}

Future<void> tapAt(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RecordedCall> writes(Harness app) => [
  for (final call in app.api.calls)
    if (call.method != 'GET') call,
];

ResourceArgs args(String id) => ResourceArgs(id);

Future<void> fill(WidgetTester tester, String hint, String text) async {
  final field = find.widgetWithText(TextField, hint);
  await tester.ensureVisible(field.first);
  await tester.enterText(field.first, text);
  await tester.pumpAndSettle();
}

Future<void> fillAt(
  WidgetTester tester,
  String hint,
  int index,
  String text,
) async {
  final field = find.widgetWithText(TextField, hint).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}
