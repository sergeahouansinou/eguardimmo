import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'properties_api.dart';

Future<(Harness, PropertiesApi)> openProperties(
  WidgetTester tester, {
  String route = RouteName.agencyPropertiesHome,
  Object? arguments,
  PropertiesApi? server,
  Size size = const Size(390, 3200),
  double textScale = 1,
  PhotoPicker? picker,
}) async {
  final api = server ?? PropertiesApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    photoPicker: picker,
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

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).hitTestable();
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Finder fieldAt(int index) => find.byType(TextFormField).at(index);

Map<String, Object?> bodyOf(RecordedCall call) =>
    call.body! as Map<String, Object?>;

const writeMethods = {'POST', 'PUT', 'PATCH', 'DELETE'};

List<RecordedCall> writesOf(Harness app) => [
  for (final call in app.api.calls)
    if (writeMethods.contains(call.method)) call,
];
