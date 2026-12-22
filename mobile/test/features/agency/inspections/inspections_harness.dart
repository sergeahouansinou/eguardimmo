import 'dart:typed_data';

import 'package:eguardimmo/core/config/provider_manager.dart';
import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/features/agency/inspections/inspections_route_names.dart';
import 'package:eguardimmo/features/agency/inspections/services/inspection_photo_cache.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'inspections_api.dart';

export 'inspections_api.dart';

final monday = DateTime(2026, 12, 21, 12);

const entriesRoute = RouteName.agencyInspections;
const exitsRoute = InspectionRoutes.exits;
const detailRoute = RouteName.agencyInspection;
const newRoute = RouteName.agencyInspectionNew;
const reportRoute = InspectionRoutes.report;
const elementRoute = InspectionRoutes.element;
const signatureRoute = InspectionRoutes.signature;
const configRoute = InspectionRoutes.config;

class SilentPdfRenderer() extends PdfRenderer {
  @override
  Future<PdfFile> open(Uint8List bytes) async => const PdfFile(
    path: '/fake.pdf',
    pageCount: 2,
    pageSizes: [Size(595, 842), Size(595, 842)],
  );

  @override
  Future<Uint8List> renderPage(
    PdfFile pdf,
    int page, {
    required int width,
  }) async => photoPng;

  @override
  Future<void> close(PdfFile pdf) async {}
}

bool _rendererProvided = false;

void provideSilentRenderer() {
  if (_rendererProvided) return;
  _rendererProvided = true;
  dependentServices.add(
    Provider<PdfRenderer>.value(value: SilentPdfRenderer()),
  );
}

void setUpInspections() {
  provideSilentRenderer();
  setUp(InspectionPhotoCache.shared.clear);
}

Future<(Harness, InspectionsApi)> openInspections(
  WidgetTester tester,
  String route, {
  Object? arguments,
  InspectionsApi? server,
  Size size = const Size(390, 1800),
  double textScale = 1,
  PickedPhoto? photo,
  DateTime? now,
  bool realAsync = false,
}) async {
  final api = server ?? InspectionsApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    now: now ?? monday,
    photoPicker: FakePhotoPicker(photo),
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  app.router.go(route, arguments: arguments ?? const ResourceArgs(''));
  realAsync ? await settleReal(tester) : await tester.pumpAndSettle();
  return (app, api);
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

List<RecordedCall> callsOf(Harness app, String method) =>
    app.api.calls.where((c) => c.method == method).toList();

/// Le décodage d'images et le rendu du PDF passent par le moteur réel : le
/// temps horloge simulée ne suffit pas, il faut laisser tourner les futures.
Future<void> settleReal(WidgetTester tester, {int rounds = 30}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}
