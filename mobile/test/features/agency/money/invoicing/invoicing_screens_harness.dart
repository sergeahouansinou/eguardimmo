import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'invoicing_fixtures.dart';

Future<({Harness app, InvoicingApi server})> openInvoicing(
  WidgetTester tester,
  String route, {
  Object? arguments,
  InvoicingApi? server,
  Size size = const Size(320, 900),
  double textScale = 1,
}) async {
  final api = server ?? InvoicingApi();
  final app = await pumpApp(
    tester,
    handler: (call) => api.call(call) ?? agencyApi(call),
    size: size,
    textScale: textScale,
    now: DateTime(2026, 12, 21, 10),
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  app.router.navigator!.pushNamed<Object?>(route, arguments: arguments);
  await tester.pumpAndSettle();
  return (app: app, server: api);
}

List<RecordedCall> writesOf(Harness app) =>
    app.api.calls.where((c) => c.method != 'GET').toList();

Finder inputByHint(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

const fieldDescription = 'Ex. Honoraires de gestion — janvier';
const fieldQuantity = 'Ex. 1 ou 1,5';
const fieldPrice = 'Ex. 850,00';
const fieldReason = 'Ex. Erreur de facturation sur le mois de mars';
const fieldCreditQuantity = 'Ex. 1 ou 0,5';

Future<void> scrollToFinder(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> typeInto(WidgetTester tester, String hint, String text) async {
  await scrollToFinder(tester, inputByHint(hint));
  await tester.enterText(inputByHint(hint), text);
  await tester.pump();
}
