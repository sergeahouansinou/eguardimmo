import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/team/screens/team_screen.dart';
import 'package:eguardimmo/features/agency/team/services/team_service.dart';
import 'package:eguardimmo/features/agency/team/team_routes.dart';
import 'package:eguardimmo/features/agency/team/widgets/team_scope.dart';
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

const organization = '0193d2a0-0000-7000-8000-0000000000aa';
const ownerId = '0198a000-0000-7000-8000-000000000001';
const adminId = '0198a000-0000-7000-8000-000000000002';
const invitedId = '0198a000-0000-7000-8000-000000000003';
const disabledId = '0198a000-0000-7000-8000-000000000004';
const membersPath = '/org/$organization/members';

Map<String, Object?> _copy(Map<String, Object?> member) => {...member};

/// Serveur d'équipe simulé : tient la liste à jour après chaque écriture.
/// `overrides` répond à la place pour simuler un refus (clé « MÉTHODE chemin »).
class TeamBackend({
  final String roles = 'team/roles_complete',
  final Map<String, Object?> overrides = const {},
}) {
  late final List<Map<String, Object?>> members = [
    for (final member in apiObject('team/members')['data']! as List<Object?>)
      _copy(member! as Map<String, Object?>),
  ];

  Map<String, Object?> _find(String id) =>
      members.firstWhere((member) => member['id'] == id);

  Object? handle(RecordedCall call) {
    final key = '${call.method} ${call.path}';
    if (overrides.containsKey(key)) return overrides[key];
    final path = call.path;
    if (path == '/me') return Fixtures.me();
    if (path == '/me/profiles') return apiFixture('agencies/profiles');
    if (path == '/notifications/unread-count') {
      return {
        'data': {'unread': 0},
      };
    }
    if (path == '/org/$organization/roles') return apiFixture(roles);
    if (path == '/org/$organization/profile') {
      final self = _find(ownerId)..addAll(_body(call));
      return {'data': self};
    }
    if (path == membersPath && call.method == 'GET') {
      return {
        'data': members,
        'meta': {'two_factor_required': false, 'seat_limit': 5},
      };
    }
    if (path == membersPath && call.method == 'POST') {
      final invited = apiObject('team/member_invited');
      members.add(invited['data']! as Map<String, Object?>);
      return invited;
    }
    if (!path.startsWith('$membersPath/')) return null;
    final parts = path.substring(membersPath.length + 1).split('/');
    final member = _find(parts.first);
    switch ((call.method, parts.length > 1 ? parts[1] : '')) {
      case ('PATCH', ''):
        member.addAll(_body(call));
      case ('DELETE', ''):
        members.remove(member);
        return null;
      case ('POST', 'invitation'):
        member['invited_at'] = '2026-12-21T10:00:00+00:00';
      case ('POST', 'deactivation'):
        member['status'] = 'disabled';
      case ('DELETE', 'deactivation'):
        member['status'] = 'active';
    }
    return {'data': member};
  }

  Map<String, Object?> _body(RecordedCall call) =>
      call.body! as Map<String, Object?>;
}

Future<FakeApiClient> pumpTeam(
  WidgetTester tester,
  TeamBackend backend, {
  Widget? screen,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final tokens = MemoryTokenStorage();
  final api = FakeApiClient(backend.handle, storage: tokens);
  final session = SessionViewModel(
    AuthService(api, tokens, deviceName: 'test'),
  );
  await tester.runAsync(() => session.signIn(Fixtures.token));
  final profiles = ProfilesViewModel(ProfilesService(api));
  await tester.runAsync(profiles.load);
  profiles.select(
    profiles.profiles.firstWhere(
      (profile) => profile.organization == organization,
    ),
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<AppClock>.value(
          value: AppClock(read: () => DateTime(2026, 12, 21, 10)),
        ),
        Provider<TeamService>(create: (c) => TeamService(c.read<ApiClient>())),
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
        home: TeamScope(
          organization: organization,
          child: screen ?? const TeamScreen(),
        ),
        onGenerateRoute: (settings) {
          final page = agencyTeamPage(settings.name, settings.arguments);
          return MaterialPageRoute<Object?>(
            settings: settings,
            builder: (_) =>
                page ?? Scaffold(body: Text('Route : ${settings.name}')),
          );
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return api;
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> openMember(WidgetTester tester, String name) async {
  await tester.tap(find.textContaining(name).first);
  await tester.pumpAndSettle();
}

List<RecordedCall> callsOf(FakeApiClient api, String method) =>
    api.calls.where((call) => call.method == method).toList();
