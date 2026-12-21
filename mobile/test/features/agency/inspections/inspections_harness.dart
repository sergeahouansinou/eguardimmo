import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'inspections_api.dart';

Future<(Harness, InspectionsApi)> openInspections(
  WidgetTester tester, {
  InspectionsApi? server,
  String route = RouteName.agencyInspections,
  Object? arguments,
  Size size = const Size(390, 1800),
  double textScale = 1,
  PhotoPickerFactory? photoPicker,
}) async {
  final api = server ?? InspectionsApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    photoPicker: photoPicker?.call(),
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  app.router.go(route, arguments: arguments ?? '');
  await tester.pumpAndSettle();
  return (app, api);
}

typedef PhotoPickerFactory = FakePhotoPicker Function();

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

List<RecordedCall> writesOf(Harness app) => app.api.calls
    .where((c) => c.method != 'GET' && c.method != 'DOWNLOAD')
    .toList();

ResourceArgs detailArgs(String id, {int tab = 0}) => ResourceArgs(id, tab: tab);
