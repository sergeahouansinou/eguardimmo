import 'dart:typed_data';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/api_fixtures.dart';
import '../../helpers/fakes.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/harness.dart';

const statement2025 = '0193a5e1-0000-7000-8000-0000000000e3';
const statement2025Superseded = '0193a5e1-0000-7000-8000-0000000000e1';
const statement2024 = '0193a5e1-0000-7000-8000-0000000000d2';
const statement2023 = '0193a5e1-0000-7000-8000-0000000000c3';
const insuranceDocument = '0193a5e1-0000-7000-8000-0000000000a5';
const unnamedDocument = '0193a5e1-0000-7000-8000-0000000000a7';

final pdfBytes = Uint8List.fromList('%PDF-1.4\n% pièce\n'.codeUnits);

/// Espace propriétaire : documents et récapitulatifs fiscaux, chacun avec la
/// fixture copiée de la réponse du vrai endpoint.
Object? papersApi(RecordedCall call) {
  if (call.method == 'DOWNLOAD') return pdfBytes;
  if (call.method != 'GET') return null;
  return switch (call.path) {
    '/owner/agencies' => apiFixture('owner/agencies'),
    '/owner/documents' => apiFixture('owner/papers_documents'),
    '/owner/tax-statements' => apiFixture('owner/tax_statements'),
    '/owner/tax-statements/$statement2025' => apiFixture(
      'owner/tax_statement_2025',
    ),
    '/owner/tax-statements/$statement2025Superseded' => apiFixture(
      'owner/tax_statement_2025_superseded',
    ),
    '/owner/tax-statements/$statement2024' => apiFixture(
      'owner/tax_statement_2024',
    ),
    '/owner/tax-statements/$statement2023' => apiFixture(
      'owner/tax_statement_2023',
    ),
    _ => null,
  };
}

Future<Harness> openPapers(
  WidgetTester tester,
  String location, {
  FakeHandler handler = papersApi,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: handler,
  location: location,
  size: size,
  textScale: textScale,
  profiles: [Fixtures.ownerProfile()],
);

Future<Harness> openDocuments(
  WidgetTester tester, {
  FakeHandler handler = papersApi,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openPapers(
  tester,
  RouteName.ownerDocuments,
  handler: handler,
  size: size,
  textScale: textScale,
);

Future<Harness> openTax(
  WidgetTester tester, {
  FakeHandler handler = papersApi,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openPapers(
  tester,
  RouteName.ownerTax,
  handler: handler,
  size: size,
  textScale: textScale,
);

String flat(String text) => text.replaceAll(RegExp(r'\s'), ' ');

Finder flatText(String text) => find.byWidgetPredicate(
  (widget) => widget is Text && flat(widget.data ?? '') == text,
  description: 'texte « $text »',
);

FakeHandler failingFirst(
  FakeHandler next, {
  required bool Function() failing,
}) =>
    (call) =>
        failing() && call.method == 'GET' && call.path != '/owner/agencies'
        ? networkFailure()
        : next(call);
