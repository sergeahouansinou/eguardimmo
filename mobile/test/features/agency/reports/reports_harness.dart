import 'dart:convert';
import 'dart:typed_data';

import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/reports/models/hub_period.dart';
import 'package:eguardimmo/features/agency/reports/models/report_kind.dart';
import 'package:eguardimmo/features/agency/reports/reports_providers.dart';
import 'package:eguardimmo/features/agency/reports/screens/attestations_screen.dart';
import 'package:eguardimmo/features/agency/reports/screens/report_screen.dart';
import 'package:eguardimmo/features/agency/reports/screens/reports_home_screen.dart';
import 'package:eguardimmo/features/auth/services/auth_service.dart';
import 'package:eguardimmo/features/auth/viewmodels/session_viewmodel.dart';
import 'package:eguardimmo/features/notifications/services/notifications_service.dart';
import 'package:eguardimmo/features/notifications/viewmodels/unread_count_viewmodel.dart';
import 'package:eguardimmo/features/profiles/services/profiles_service.dart';
import 'package:eguardimmo/features/profiles/viewmodels/profiles_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';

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
    switch ('${call.method} $path') {
      case 'GET /me':
        return Fixtures.me();
      case 'GET /me/profiles':
        return apiFixture('agencies/profiles');
      case 'GET /notifications/unread-count':
        return {
          'data': {'unread': 0},
        };
    }
    final key = '${call.method} ${path.replaceFirst('/org/$orgId', '')}';
    if (overrides.containsKey(key)) return overrides[key];
    final report = RegExp(
      r'^(GET|POST|PATCH|DELETE|DOWNLOAD) /reporting/management-reports/([0-9a-f-]{36})(/\w+(?:\.\w+)?)?$',
    ).firstMatch(key);
    if (report != null) return _report(call, report);
    return switch (key) {
      'GET /roles' => apiFixture(roles),
      'GET /reporting/management-reports' => list,
      _ when key.startsWith('DOWNLOAD /reporting/mandants/') => csvBytes,
      'GET /reporting/management-reports/overview' => apiFixture(
        'agency/reports/reports_board',
      ),
      'POST /reporting/management-reports' => apiFixture(
        'agency/reports/report_store_created',
      ),
      'GET /reporting/finance/revenue-expenses' => apiFixture(
        'agency/reports/analytics/revenue_expenses',
      ),
      'GET /reporting/finance/occupancy' => apiFixture(
        'agency/reports/analytics/occupancy',
      ),
      'GET /reporting/finance/aging' => apiFixture(
        'agency/reports/analytics/aging',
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
        final body = call.body;
        final scheduled =
            body is Map<String, Object?> && body.containsKey('scheduled_for');
        reports[id] = _detail(
          scheduled ? 'report_scheduled' : 'report_published',
          id,
        );
      case ('POST', '/discard'):
        reports[id] = {
          'data': {
            ...(current['data']! as Map<String, Object?>),
            'status': 'discarded',
          },
        };
        return apiFixture('agency/reports/report_discarded');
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

/// La liste réelle des comptes rendus avec des mandants dus (la fixture
/// capturée n'en contient aucun) : même enveloppe, seule `meta.due` change.
Map<String, Object?> listWithDue(Map<String, String> mandants) {
  final copy = jsonDecode(
    jsonEncode(apiObject('agency/reports/reports_list')),
  ) as Map<String, Object?>;
  final meta = copy['meta']! as Map<String, Object?>;
  final due = meta['due']! as Map<String, Object?>;
  due['mandants'] = [
    for (final entry in mandants.entries)
      {'party_id': entry.key, 'name': entry.value},
  ];
  return copy;
}

/// La matrice réelle du comptable où la préparation des rapports est
/// ramenée à la lecture : seule la valeur du domaine `reporting` change.
Map<String, Object?> readOnlyRoles() {
  final copy = jsonDecode(
    jsonEncode(apiFixture('agency/roles_accountant')),
  ) as Map<String, Object?>;
  final data = copy['data']! as Map<String, Object?>;
  for (final domain in (data['domains']! as List<Object?>)) {
    final entry = domain! as Map<String, Object?>;
    if (entry['key'] == 'reporting') {
      (entry['levels']! as Map<String, Object?>)['accountant'] = 'read';
    }
  }
  return copy;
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
  ReportKind kind = ReportKind.managementReport,
  HubPeriod period = HubPeriod.year,
  String? id = generatedId,
  String? lease,
  ReportsApi? server,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool settle = true,
}) async {
  SharedPreferences.setMockInitialValues({});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final backend = server ?? ReportsApi();
  final tokens = MemoryTokenStorage();
  final api = FakeApiClient(backend.call, storage: tokens);
  final session = SessionViewModel(
    AuthService(api, tokens, deviceName: 'test'),
  );
  await tester.runAsync(() => session.signIn(Fixtures.token));
  final profiles = ProfilesViewModel(ProfilesService(api));
  await tester.runAsync(profiles.load);
  final sharer = FakeFileSharer();
  final navigated = <RouteSettings>[];
  final (providers, home) = switch (screen) {
    Screen.home => (
      reportsHomeProviders(orgId),
      const ReportsHomeScreen(organization: orgId),
    ),
    Screen.report => (
      reportDetailProviders(orgId, period: period),
      ReportScreen(
        organization: orgId,
        kind: kind,
        period: period,
        reportId: id,
      ),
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
        ChangeNotifierProvider<SessionViewModel>.value(value: session),
        ChangeNotifierProvider<ProfilesViewModel>.value(value: profiles),
        ChangeNotifierProvider<UnreadCountViewModel>(
          create: (_) =>
              UnreadCountViewModel(NotificationsService(api))..load(),
        ),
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
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
  return ReportsApp(api, sharer, backend, navigated);
}

List<RecordedCall> callsTo(ReportsApp app, String method, String suffix) => app
    .api
    .calls
    .where(
      (c) => c.method == method && c.path.split('?').first.endsWith(suffix),
    )
    .toList();
