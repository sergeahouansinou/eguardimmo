import 'dart:typed_data';

import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/money/rent/rent_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/fakes.dart';
import 'rent_fixtures.dart';

class FakeRentPdfRenderer() extends PdfRenderer {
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

Future<({FakeApiClient api, RentApi server})> openRent(
  WidgetTester tester,
  String route, {
  Object? arguments,
  RentApi? server,
  Size size = const Size(320, 900),
  double textScale = 1,
}) async {
  final backend = server ?? RentApi();
  final api = FakeApiClient(backend.call);
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Route<Object?> generate(RouteSettings settings) => MaterialPageRoute<Object?>(
    settings: settings,
    builder: (_) =>
        rentPageWith(
          settings.name,
          settings.arguments,
          ({required providers, required child}) => Builder(
            builder: (context) => MultiProvider(
              providers: providers(context, agencyOrgId),
              child: child,
            ),
          ),
        ) ??
        const SizedBox.shrink(),
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<FileSharer>.value(value: FakeFileSharer()),
        Provider<MediaCache>.value(value: MemoryMediaCache()),
        Provider<PdfRenderer>.value(value: FakeRentPdfRenderer()),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        initialRoute: route,
        onGenerateInitialRoutes: (_) => [
          generate(RouteSettings(name: route, arguments: arguments)),
        ],
        onGenerateRoute: generate,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (api: api, server: backend);
}
