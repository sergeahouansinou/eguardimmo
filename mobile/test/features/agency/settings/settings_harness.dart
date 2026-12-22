import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
import 'package:eguardimmo/features/agency/settings/widgets/settings_scope.dart';
import 'package:eguardimmo/features/agency/subscription/services/subscription_service.dart';
import 'package:eguardimmo/features/agency/team/services/team_service.dart';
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

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';

const orgId = '0193d2a0-0000-7000-8000-0000000000aa';
const base = '/org/$orgId';
const settingsPath = '$base/settings';

/// Faux serveur des paramètres : la liste part des réponses réelles capturées
/// (test/fixtures/api/settings) et se met à jour à chaque écriture, comme le
/// fait le serveur (section remplacée, `customized` à vrai).
class SettingsBackend({
  var String roles = 'organization/roles_owner',
  var String? legal = 'organization/legal_identity',
  var String members = 'team/members',
  var String? subscription = 'subscription/subscription_trialing',
  var String list = 'settings/list_default',
  var Object? Function(RecordedCall call)? onCall,
}) {
  late final List<Map<String, Object?>> entries = [
    for (final entry in apiObject(list)['data']! as List<Object?>)
      {...(entry! as Map<String, Object?>)},
  ];

  Object? handle(RecordedCall call) {
    final custom = onCall?.call(call);
    if (custom != null) return custom;
    final key = '${call.method} ${call.path}';
    switch (key) {
      case 'GET /me':
        return Fixtures.me();
      case 'GET /me/profiles':
        return Fixtures.profiles([
          Fixtures.organizationProfile(kind: 'agency'),
        ]);
      case 'GET /notifications/unread-count':
        return {
          'data': {'unread': 0},
        };
      case 'GET $base':
        return apiFixture('organization/organization');
      case 'PATCH $base':
        return apiFixture('organization/organization_timezone');
      case 'GET $base/roles':
        return apiFixture(roles);
      case 'GET $base/legal-identity':
        return legal == null
            ? apiProblem(
                'organization/problem_legal_identity_not_found',
                status: 404,
              )
            : apiFixture(legal!);
      case 'PUT $base/legal-identity':
        return apiFixture('organization/legal_identity');
      case 'GET $base/members':
        return apiFixture(members);
      case 'GET $base/subscription':
        return subscription == null
            ? apiProblem(
                'subscription/problem_subscription_not_found',
                status: 404,
              )
            : apiFixture(subscription!);
      case 'GET $settingsPath':
        return {'data': entries};
      case 'DELETE $settingsPath':
        return apiFixture('settings/list_reset');
    }
    if (call.method == 'PUT' && call.path.startsWith('$settingsPath/')) {
      final section = call.path.substring(settingsPath.length + 1);
      final entry = entries.firstWhere((e) => e['section'] == section);
      entry
        ..['customized'] = true
        ..['values'] = call.body;
      return {'data': entry};
    }
    return null;
  }
}

class SettingsApp({
  required final FakeApiClient api,
  required final SettingsBackend backend,
}) {
  List<RecordedCall> writes() => [
    for (final call in api.calls)
      if (call.method != 'GET' && call.method != 'DOWNLOAD') call,
  ];

  RecordedCall put(String section) => api.calls.lastWhere(
    (call) => call.method == 'PUT' && call.path == '$settingsPath/$section',
  );

  List<RecordedCall> puts(String path) => [
    for (final call in api.calls)
      if (call.method == 'PUT' && call.path == path) call,
  ];
}

/// Ouvre [screen] sous la portée des paramètres, avec les services de
/// l'application. `route` permet d'aller d'un écran à un autre.
Future<SettingsApp> pumpSettings(
  WidgetTester tester, {
  required Widget screen,
  SettingsBackend? backend,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool withOffer = false,
  bool settle = true,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = backend ?? SettingsBackend();
  final tokens = MemoryTokenStorage();
  final api = FakeApiClient(server.handle, storage: tokens);
  final session = SessionViewModel(
    AuthService(api, tokens, deviceName: 'test'),
  );
  await tester.runAsync(() => session.signIn(Fixtures.token));
  final profiles = ProfilesViewModel(ProfilesService(api));
  await tester.runAsync(profiles.load);
  profiles.select(
    profiles.profiles.firstWhere((profile) => profile.organization == orgId),
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<AppClock>.value(
          value: AppClock(read: () => DateTime(2026, 12, 22, 12)),
        ),
        Provider<OrganizationService>.value(value: OrganizationService(api)),
        Provider<TeamService>.value(value: TeamService(api)),
        Provider<SubscriptionService>.value(value: SubscriptionService(api)),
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
        onGenerateRoute: (settings) => MaterialPageRoute<Object?>(
          settings: settings,
          builder: (_) => settings.name == '/'
              ? SettingsScope(
                  organization: orgId,
                  withOffer: withOffer,
                  child: screen,
                )
              : Scaffold(body: Center(child: Text('Route : ${settings.name}'))),
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return SettingsApp(api: api, backend: server);
}

Finder get mainScrollable => find.byType(Scrollable).first;

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: mainScrollable);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> tapLabel(WidgetTester tester, String label) async {
  final finder = find.bySemanticsLabel(label);
  await scrollTo(tester, finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

Finder textField(String label) => find.bySemanticsLabel(label);

Future<void> typeIn(WidgetTester tester, String label, String text) async {
  await scrollTo(tester, find.bySemanticsLabel(label));
  final finder = find.descendant(
    of: find.bySemanticsLabel(label),
    matching: find.byType(TextField),
  );
  await scrollTo(tester, finder.first);
  await tester.enterText(finder.first, text);
  await tester.pump();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Sauvegarder'));
  await tester.pumpAndSettle();
}

extension RecordedCallJson on RecordedCall {
  Map<String, Object?> get json => body! as Map<String, Object?>;
}
