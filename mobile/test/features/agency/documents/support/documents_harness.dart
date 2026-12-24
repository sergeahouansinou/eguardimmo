import 'dart:typed_data';

import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'documents_api.dart';

class SilentPdfRenderer() extends PdfRenderer {
  @override
  Future<PdfFile> open(Uint8List bytes) async => const PdfFile(
    path: '/fake.pdf',
    pageCount: 1,
    pageSizes: [Size(595, 842)],
  );

  @override
  Future<Uint8List> renderPage(
    PdfFile pdf,
    int page, {
    required int width,
  }) async => tinyPng;

  @override
  Future<void> close(PdfFile pdf) async {}
}

Future<(Harness, DocumentsApi)> openDocuments(
  WidgetTester tester, {
  DocumentsApi? server,
  String path = RouteName.agencyDocumentsHome,
  Object? arguments,
  Size size = const Size(390, 1800),
  double textScale = 1,
  PhotoPicker? photoPicker,
  Map<String, Object> preferences = const {},
  bool settle = true,
}) async {
  final api = server ?? DocumentsApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    photoPicker: photoPicker,
    pdfRenderer: SilentPdfRenderer(),
    preferences: preferences,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(app.router.navigator!, path, arguments: arguments);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 200));
  }
  return (app, api);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
