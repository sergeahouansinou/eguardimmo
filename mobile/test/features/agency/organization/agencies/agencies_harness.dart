import 'dart:async';

import 'package:eguardimmo/core/media/media_repository.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/organization/services/organization_service.dart';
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

import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/fakes.dart';
import '../../../../helpers/fixtures.dart';

const portId = '0193d2a0-0000-7000-8000-0000000000aa';
const boissyId = '0193d2a0-0000-7000-8000-0000000000bb';
const acaciasId = '0193d2a0-0000-7000-8000-0000000000cc';
const carrieresId = '0193d2a0-0000-7000-8000-0000000000dd';
const createdId = '0193d2a0-0000-7000-8000-0000000000ee';
const screenRoute = '/ecran';

/// Faux serveur : chaque route répond avec la réponse réelle capturée
/// (test/fixtures/api), modifiable par test via [onCall].
class AgenciesBackend({
  var String profiles = 'agencies/profiles',
  var String roles = 'organization/roles_owner',
  var String? legal = 'organization/legal_identity',
  var String organization = 'organization/organization',
  final Map<String, bool>? listed,
  var Object? Function(RecordedCall call)? onCall,
}) {
  late final Map<String, bool> _listed = {...?listed};

  Object? handle(RecordedCall call) {
    final custom = onCall?.call(call);
    if (custom != null) return custom;
    final publicProfile = RegExp(r'^/org/([0-9a-f-]{36})/public-profile$')
        .firstMatch(call.path);
    if (publicProfile != null) {
      final id = publicProfile.group(1)!;
      if (call.method == 'PUT') {
        _listed[id] = (call.body! as Map<String, Object?>)['listed']! as bool;
      }
      return {
        'data': {
          'ref': 'ref-$id',
          'listed': _listed[id] ?? false,
          'show_phone': true,
          'show_email': false,
          'verified': false,
        },
      };
    }
    switch ((call.method, call.path)) {
      case ('GET', '/me'):
        return Fixtures.me();
      case ('GET', '/me/profiles'):
        return apiFixture(profiles);
      case ('GET', '/notifications/unread-count'):
        return {
          'data': {'unread': 0},
        };
      case ('GET', '/org/$portId'):
        return apiFixture(organization);
      case ('GET', '/org/$portId/roles'):
        return apiFixture(roles);
      case ('GET', '/org/$portId/legal-identity'):
        return legal == null
            ? apiProblem(
                'organization/problem_legal_identity_not_found',
                status: 404,
              )
            : apiFixture(legal!);
      case ('DOWNLOAD', _):
        return tinyPng;
    }
    return null;
  }
}

class AgenciesApp({
  required final FakeApiClient api,
  required final ProfilesViewModel profiles,
  required final GlobalKey<NavigatorState> navigator,
  required final FakePhotoPicker picker,
}) {
  List<RecordedCall> writes() => [
    for (final call in api.calls)
      if (call.method != 'GET' && call.method != 'DOWNLOAD') call,
  ];

  List<RecordedCall> calls(String method, String path) => [
    for (final call in api.calls)
      if (call.method == method && call.path == path) call,
  ];
}

/// Ouvre [page] au-dessus d'un accueil, sous les services de l'application :
/// les routes inconnues affichent « Route : nom arguments ».
Future<AgenciesApp> pumpAgencies(
  WidgetTester tester, {
  required Widget Function() page,
  AgenciesBackend? backend,
  String? activeOrganization = portId,
  Size size = const Size(390, 844),
  double textScale = 1,
  FakePhotoPicker? picker,
  bool settle = true,
}) async {
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final server = backend ?? AgenciesBackend();
  final tokens = MemoryTokenStorage();
  final api = FakeApiClient(server.handle, storage: tokens);
  final session = SessionViewModel(
    AuthService(api, tokens, deviceName: 'test'),
  );
  api.onSessionExpired = session.expire;
  await tester.runAsync(() => session.signIn(Fixtures.token));
  final profiles = ProfilesViewModel(ProfilesService(api));
  await tester.runAsync(profiles.load);
  if (activeOrganization != null) {
    profiles.select(
      profiles.profiles.firstWhere(
        (profile) => profile.organization == activeOrganization,
      ),
    );
  }
  final navigator = GlobalKey<NavigatorState>();
  final photos = picker ?? FakePhotoPicker();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider<MediaRepository>.value(
          value: MediaRepository(api, MemoryMediaCache())..bind('user-1'),
        ),
        Provider<PhotoPicker>.value(value: photos),
        Provider<AppClock>.value(value: AppClock(read: () => Fixtures.today)),
        Provider<OrganizationService>.value(value: OrganizationService(api)),
        ChangeNotifierProvider<SessionViewModel>.value(value: session),
        ChangeNotifierProvider<ProfilesViewModel>.value(value: profiles),
        ChangeNotifierProvider<UnreadCountViewModel>(
          create: (_) =>
              UnreadCountViewModel(NotificationsService(api))..load(),
        ),
      ],
      child: MaterialApp(
        navigatorKey: navigator,
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: Center(child: Text('Accueil'))),
        onGenerateRoute: (settings) => MaterialPageRoute<Object?>(
          settings: settings,
          builder: (_) => settings.name == screenRoute
              ? page()
              : Scaffold(
                  body: Center(
                    child: Text(
                      'Route : ${settings.name} ${settings.arguments}',
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
  unawaited(navigator.currentState!.pushNamed<Object?>(screenRoute));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  return AgenciesApp(
    api: api,
    profiles: profiles,
    navigator: navigator,
    picker: photos,
  );
}
