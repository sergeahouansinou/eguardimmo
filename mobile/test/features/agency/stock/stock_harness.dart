import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'stock_api.dart';

Future<(Harness, StockApi)> openStock(
  WidgetTester tester, {
  String route = RouteName.agencyStockHome,
  Object? arguments,
  StockApi? server,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  final api = server ?? StockApi();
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

List<RecordedCall> writesOf(Harness app) => [
  for (final call in app.api.calls)
    if (const {'POST', 'PUT', 'PATCH', 'DELETE'}.contains(call.method)) call,
];

Map<String, Object?> bodyOf(RecordedCall call) =>
    call.body! as Map<String, Object?>;

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).hitTestable();
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}
