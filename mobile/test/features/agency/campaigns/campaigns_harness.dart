import 'package:eguardimmo/core/config/provider_manager.dart';
import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/routes/page_routes.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/security/payment_redirect_policy.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/services/payment_sheet.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/services/token_storage.dart';
import 'package:eguardimmo/core/services/url_opener.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/features/agency/campaigns/campaigns_providers.dart';
import 'package:eguardimmo/features/agency/campaigns/campaigns_routes.dart';
import 'package:eguardimmo/features/profiles/models/app_profile.dart';
import 'package:eguardimmo/features/profiles/viewmodels/profiles_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/test_router.dart';

const organization = '0193d2a0-0000-7000-8000-0000000000aa';
const campaignsPath = '/org/$organization/campaigns';

Route<Object?> _route(RouteSettings settings) {
  final page = agencyCampaignsPage(settings.name, settings.arguments);
  return page == null
      ? RouterManager.generateRoute(settings)
      : slideInRoute(page, settings);
}

/// Les routes des diffusions ne sont pas encore branchées dans le routeur
/// global : ce harnais ajoute leurs providers et leur générateur de routes à
/// ceux de l'application, puis ouvre l'écran demandé avec le profil agence.
Future<Harness> pumpCampaigns(
  WidgetTester tester, {
  required FakeHandler handler,
  String location = '/profil/agence/campagnes',
  Object? arguments,
  Size size = const Size(390, 844),
  double textScale = 1,
  List<PickedAttachment> pickable = const [],
}) async {
  SharedPreferences.setMockInitialValues(const {});
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final tokens = MemoryTokenStorage(Fixtures.token);
  final api = FakeApiClient((call) {
    final answer = handler(call);
    if (answer != null) return answer;
    if (call.path == '/me') return Fixtures.me();
    if (call.path == '/me/profiles') {
      return Fixtures.profiles([Fixtures.organizationProfile(kind: 'agency')]);
    }
    return null;
  }, storage: tokens);
  final router = TestRouter();
  final sharer = FakeFileSharer();
  final opener = FakeUrlOpener();
  final sheet = FakePaymentSheet();
  final navigatorKey = GlobalKey<NavigatorState>();

  await tester.pumpWidget(
    MultiProvider(
      key: UniqueKey(),
      providers: [
        Provider<TokenStorage>.value(value: tokens),
        Provider<AppClock>.value(value: AppClock(read: () => Fixtures.today)),
        Provider<ApiClient>.value(value: api),
        Provider<FileSharer>.value(value: sharer),
        Provider<MediaCache>.value(value: MemoryMediaCache()),
        Provider<UrlOpener>.value(value: opener),
        Provider<PaymentSheet>.value(value: sheet),
        Provider<PhotoPicker>.value(value: FakePhotoPicker()),
        Provider<AttachmentPicker>.value(value: FakeAttachmentPicker(pickable)),
        Provider<PaymentRedirectPolicy>.value(
          value: PaymentRedirectPolicy(const {'pay.fake.invalid'}),
        ),
        ...dependentServices,
        ...campaignsProviders,
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        theme: AppTheme.light(),
        locale: const Locale('fr', 'FR'),
        supportedLocales: const [Locale('fr', 'FR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        onGenerateInitialRoutes: RouterManager.initialRoutes,
        onGenerateRoute: _route,
        navigatorObservers: [router],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  final profiles = Provider.of<ProfilesViewModel>(
    tester.element(find.byType(MaterialApp)),
    listen: false,
  );
  profiles.select(
    profiles.profiles.firstWhere((p) => p.kind != ProfileKind.traveler),
  );
  router.navigator!.pushNamed<Object?>(location, arguments: arguments).ignore();
  await tester.pumpAndSettle();
  return Harness(
    api: api,
    tokens: tokens,
    router: router,
    sharer: sharer,
    opener: opener,
    sheet: sheet,
  );
}
