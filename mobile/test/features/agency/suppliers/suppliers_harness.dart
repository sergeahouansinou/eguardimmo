import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'suppliers_api.dart';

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

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
