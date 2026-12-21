import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/reports/reports_providers.dart';
import 'package:eguardimmo/features/agency/reports/screens/attestations_screen.dart';
import 'package:eguardimmo/features/agency/reports/screens/report_screen.dart';
import 'package:eguardimmo/features/agency/reports/screens/reports_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

const orgId = '01a29880-f48a-7235-973f-c605f33c39c1';
const generatedId = '01a29880-f607-7166-aefb-3dadeb53cc6f';
const draftId = '01a29880-f61d-71ce-8499-193870c53762';
const rectifiedId = '01a29880-f66a-7105-82fd-08d0d084b0a8';
const mandantId = '01a29880-f4a6-7318-9665-73e4695561d2';
const leaseId = '01a1ef81-4fb4-70fa-a070-6b296b02b3e9';
final today = DateTime(2026, 12, 21, 12);
final pdfBytes = Uint8List.fromList('%PDF-1.4 test'.codeUnits);
final csvBytes = Uint8List.fromList('ligne;montant\n1;700\n'.codeUnits);

Map<String, Object?> _copy(String fixture) =>
    Map<String, Object?>.of(apiObject('agency/reports/$fixture'));

/// Serveur du module Rapports : les fiches gardent leur état entre deux
/// appels pour que les écritures soient relues telles que le serveur les
/// renverrait. `overrides` impose la réponse d'une route (`METHODE /chemin`).
class ReportsApi() {
  final Map<String, Object?> overrides = {};
  String roles = 'agency/roles_manager';
  late final Map<String, Map<String, Object?>> reports = {
    generatedId: _copy('report_generated'),
    draftId: _copy('report_draft'),
  };
  Map<String, Object?> list = _copy('reports_list');

  Map<String, Object?> _detail(String fixture, String id) {
    final body = _copy(fixture);
    return {
      'data': {...(body['data']! as Map<String, Object?>), 'id': id},
    };
  }

  Object? call(RecordedCall call) {
    final path = call.path.split('?').first;
    final key = '${call.method} ${path.replaceFirst('/org/$orgId', '')}';
    if (overrides.containsKey(key)) return overrides[key];
    final report = RegExp(
      r'^(GET|POST|PATCH|DELETE|DOWNLOAD) /reporting/management-reports/([0-9a-f-]{36})(/\w+(?:\.\w+)?)?$',
    ).firstMatch(key);
    if (report != null) return _report(call, report);
    return switch (key) {
      'GET /roles' => apiFixture(roles),
      'GET /reporting/management-reports' => list,
      'GET /reporting/management-reports/overview' => apiFixture(
        'agency/reports/reports_board',
      ),
      'POST /reporting/management-reports' => apiFixture(
        'agency/reports/report_store_created',
      ),
      'GET /leases' => apiFixture('agency/leases'),
      'GET /reporting/attestations' => apiFixture(
        'agency/reports/attestations_list',
      ),
      'POST /reporting/leases/$leaseId/attestations' =>
        (call.body! as Map<String, Object?>)['type'] == 'residence'
            ? apiFixture('agency/reports/attestation_residence')
            : apiFixture('agency/reports/attestation_rent'),
      'DOWNLOAD /reporting/attestations/01a29881-3251-7268-8a55-fa046be3f039/pdf' =>
        pdfBytes,
      _ when key.startsWith('GET /leases/') => _lease(path),
      _ when key.startsWith('GET /reporting/leases/') => apiFixture(
        'agency/reports/attestations_list_lease',
      ),
      _ => null,
    };
  }

  Object? _lease(String path) {
    final id = path.split('/').last;
    final leases = (apiObject('agency/leases')['data']! as List<Object?>)
        .cast<Map<String, Object?>>();
    for (final lease in leases) {
      if (lease['id'] == id) return {'data': lease};
    }
    return problem(404, 'lease_not_found', 'Bail introuvable.');
  }

  Object? _report(RecordedCall call, RegExpMatch match) {
    final method = match.group(1)!;
    final id = match.group(2)!;
    final action = match.group(3);
    final current = reports[id];
    if (current == null) {
      return problem(404, 'report_not_found', 'Compte rendu introuvable.');
    }
    switch ((method, action)) {
      case ('GET', null):
        return current;
      case ('DOWNLOAD', '/pdf'):
        return pdfBytes;
      case ('DOWNLOAD', '/lines.csv'):
        return csvBytes;
      case ('PATCH', null):
        reports[id] = _detail('report_updated', id);
      case ('POST', '/generate'):
        reports[id] = _detail('report_generated', id);
      case ('POST', '/publish'):
        reports[id] = _detail('report_published', id);
      case ('POST', '/discard'):
        reports[id] = _detail('report_discarded', id);
      case ('DELETE', '/schedule'):
        reports[id] = _detail('report_unscheduled', id);
      case ('POST', '/rectify'):
        reports[rectifiedId] = _detail('report_rectified', rectifiedId);
        return apiFixture('agency/reports/report_rectified');
      default:
        return null;
    }
    return reports[id];
  }
}

ApiException forbidden() =>
    problem(403, 'forbidden', 'Vous n’avez pas accès à cette ressource.');

class ReportsApp(
  final FakeApiClient api,
  final FakeFileSharer sharer,
  final ReportsApi server,
  final List<RouteSettings> navigated,
) {}

enum Screen() {
  home,
  report,
  attestations,
}

Future<ReportsApp> pumpReports(
  WidgetTester tester, {
  Screen screen = Screen.home,
  String id = generatedId,
  String? lease,
  ReportsApi? server,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = server ?? ReportsApi();
  final api = FakeApiClient(backend.call);
  final sharer = FakeFileSharer();
  final navigated = <RouteSettings>[];
  final (providers, home) = switch (screen) {
    Screen.home => (
      reportsHomeProviders(orgId),
      const ReportsHomeScreen(organization: orgId),
    ),
    Screen.report => (
      reportDetailProviders(orgId, id),
      const ReportScreen(organization: orgId),
    ),
    Screen.attestations => (
      attestationsProviders(orgId, leaseId: lease),
      const AttestationsScreen(organization: orgId),
    ),
  };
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
        onGenerateRoute: (settings) {
          navigated.add(settings);
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const SizedBox(),
          );
        },
        home: MultiProvider(providers: providers, child: home),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ReportsApp(api, sharer, backend, navigated);
}

List<RecordedCall> callsTo(ReportsApp app, String method, String suffix) => app
    .api
    .calls
    .where(
      (c) => c.method == method && c.path.split('?').first.endsWith(suffix),
    )
    .toList();
