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

const sheetDescription = 'Ex. Honoraires de gestion — décembre 2026';
const sheetQuantity = 'Ex. 1';
const creditReason = 'Ex. remise commerciale, facture émise par erreur…';
const dialogReason = 'Ex. Facture émise par erreur';
const searchInvoices = 'Numéro de facture ou destinataire…';
const searchCreditNotes = 'Numéro, facture ou destinataire…';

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

Future<void> tapText(WidgetTester tester, String text, {int index = 0}) async {
  final finder = find.text(text).at(index);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openRowMenu(WidgetTester tester, String number) async {
  final button = find.byTooltip('Actions pour $number');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Object? issued(String id, {String number = 'F-2026-0007'}) => {
  'data': invoiceJson(id: id, number: number),
};

Object? creditNoteIssued() => {
  'data': invoiceJson(
    id: creditNoteId,
    kind: 'credit_note',
    number: 'AV-2026-0004',
    creditedInvoiceId: invoiceId,
    payments: [],
  ),
};

/// Le harnais ne fournit pas le moteur PDF : la visionneuse échoue après avoir
/// demandé le fichier ; cette action constate l'échec attendu, et lui seul.
Future<void> openPdf(
  WidgetTester tester,
  Harness app,
  Future<void> Function() action,
  String path,
) async {
  final previous = FlutterError.onError;
  final errors = <String>[];
  FlutterError.onError = (details) => errors.add(details.exceptionAsString());
  try {
    await action();
    await tester.pumpAndSettle();
  } finally {
    FlutterError.onError = previous;
  }
  expect(errors, isNotEmpty);
  expect(errors, everyElement(contains('PdfRenderer')));
  expect(
    app.api.calls.where((c) => c.method == 'DOWNLOAD').map((c) => c.path),
    contains(path),
  );
}
