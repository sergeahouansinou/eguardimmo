import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/single_child_widget.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'leases_api.dart';

Future<Harness> openLeases(
  WidgetTester tester,
  LeasesApi server, {
  String? path,
  Object? arguments,
  Size size = const Size(390, 1600),
  double textScale = 1,
  List<SingleChildWidget> extraProviders = const [],
}) async {
  final app = await pumpApp(
    tester,
    handler: server.call,
    size: size,
    textScale: textScale,
    extraProviders: extraProviders,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(
    app.router.navigator!,
    path ?? RouteName.agencyLeasesHome,
    arguments: arguments,
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterInto(
  WidgetTester tester,
  String placeholder,
  String text,
) async {
  final field = find.widgetWithText(TextField, placeholder).first;
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Object? apiEmptyPage() => {
  'data': <Object?>[],
  'meta': {'has_more': false, 'next_cursor': null},
};
