import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../../helpers/agency_api.dart';
import '../../../../../helpers/fixtures.dart';
import '../../../../../helpers/harness.dart';
import 'regularization_fixtures.dart';

/// Ouvre une route de régularisation dans l'application réelle : profil
/// d'agence choisi, route enregistrée par le routeur, serveur [server].
Future<(Harness, ChargesApi)> openCharges(
  WidgetTester tester,
  String route, {
  Object? arguments,
  ChargesApi? server,
  Size size = const Size(320, 1400),
  double textScale = 1,
}) async {
  final api = server ?? ChargesApi();
  final app = await pumpApp(
    tester,
    handler: (call) => api.call(call) ?? agencyApi(call),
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

ResourceArgs args(String id, {int tab = 0}) => ResourceArgs(id, tab: tab);

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapButton(WidgetTester tester, String label) async {
  final finder = find.widgetWithText(InkWell, label).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
