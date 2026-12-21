import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/reports/analytics_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';

const orgId = '0193d2a0-0000-7000-8000-0000000000aa';
const mandantAwa = '01a1ef81-7000-7000-8000-000000000001';
final today = DateTime(2026, 11, 15, 12);
final csvBytes = Uint8List.fromList('mandant;lots\nAwa Diallo;3\n'.codeUnits);

/// Serveur de l'analytique : chaque route répond avec la fixture réelle ;
/// `overrides` impose la réponse d'une route (`METHODE /chemin`).
class AnalyticsApi() {
  final Map<String, Object?> overrides = {};

  Object? call(RecordedCall call) {
    final path = call.path.split('?').first;
    final key =
        '${call.method} ${path.replaceFirst('/org/$orgId/reporting', '')}';
    if (overrides.containsKey(key)) return overrides[key];
    return switch (key) {
      'GET /agency-analytics' => apiFixture(
        'agency/reports/analytics/analytics',
      ),
      'DOWNLOAD /agency-analytics/export' => csvBytes,
      'GET /finance/revenue-expenses' => apiFixture(
        'agency/reports/analytics/revenue_expenses',
      ),
      'GET /finance/occupancy' => apiFixture(
        'agency/reports/analytics/occupancy',
      ),
      'GET /finance/aging' => apiFixture('agency/reports/analytics/aging'),
      _ => null,
    };
  }
}

ApiException forbidden() =>
    problem(403, 'forbidden', 'Vous n’avez pas accès à cette ressource.');

class AnalyticsApp(
  final FakeApiClient api,
  final FakeFileSharer sharer,
  final AnalyticsApi server,
) {}

Future<AnalyticsApp> pumpAnalytics(
  WidgetTester tester, {
  AnalyticsApi? server,
  Size size = const Size(390, 3000),
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = server ?? AnalyticsApi();
  final api = FakeApiClient(backend.call);
  final sharer = FakeFileSharer();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<FileSharer>.value(value: sharer),
        Provider<AppClock>.value(value: AppClock(read: () => today)),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const AnalyticsRoute(organization: orgId),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return AnalyticsApp(api, sharer, backend);
}

List<RecordedCall> callsTo(AnalyticsApp app, String suffix) => app.api.calls
    .where((c) => c.path.split('?').first.endsWith(suffix))
    .toList();
