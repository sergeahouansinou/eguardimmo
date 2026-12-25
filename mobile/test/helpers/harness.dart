import 'package:eguardimmo/core/config/provider_manager.dart';
import 'package:eguardimmo/core/documents/pdf_renderer.dart';
import 'package:eguardimmo/core/media/media_cache.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/incoming_links.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/security/payment_redirect_policy.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/core/services/app_clock.dart';
import 'package:eguardimmo/core/services/attachment_picker.dart';
import 'package:eguardimmo/core/services/file_sharer.dart';
import 'package:eguardimmo/core/services/payment_sheet.dart';
import 'package:eguardimmo/core/services/phone_launcher.dart';
import 'package:eguardimmo/core/services/photo_picker.dart';
import 'package:eguardimmo/core/services/token_storage.dart';
import 'package:eguardimmo/core/services/url_opener.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:eguardimmo/core/theme/brightness_sync.dart';
import 'package:eguardimmo/features/auth/services/auth_preferences_service.dart';
import 'package:eguardimmo/features/auth/services/social_sign_in.dart';
import 'package:eguardimmo/features/profiles/models/app_profile.dart';
import 'package:eguardimmo/features/profiles/widgets/profile_menu_button.dart';
import 'package:eguardimmo/features/sebook/services/device_locator.dart';
import 'package:eguardimmo/features/sebook/services/map_tiles.dart';
import 'package:eguardimmo/features/sebook/widgets/video/video_playback.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_video.dart';
import 'fakes.dart';
import 'fixtures.dart';
import 'map_fakes.dart';
import 'test_router.dart';

class Harness({
  required final FakeApiClient api,
  required final MemoryTokenStorage tokens,
  required final TestRouter router,
  required final FakeFileSharer sharer,
  required final FakeUrlOpener opener,
  required final FakePaymentSheet sheet,
}) {}

/// Handler de base : session connectée (`/me`, `/me/profiles`), le reste est
/// délégué à [extra] ; une route inconnue lève une erreur de test explicite.
FakeHandler appHandler(
  FakeHandler extra, {
  bool signedIn = true,
  List<Map<String, Object?>>? profiles,
}) {
  return (call) {
    final answer = extra(call);
    if (answer != null) return answer;
    if (call.path == '/me') {
      return signedIn
          ? Fixtures.me()
          : problem(401, 'unauthenticated', 'Non authentifié.');
    }
    if (call.path == '/me/profiles') {
      return Fixtures.profiles(profiles ?? [Fixtures.tenantProfile()]);
    }
    return null;
  };
}

Future<Harness> pumpApp(
  WidgetTester tester, {
  required FakeHandler handler,
  bool signedIn = true,
  String location = RouteName.explore,
  Size size = const Size(390, 844),
  double textScale = 1,
  bool disableAnimations = false,
  List<Map<String, Object?>>? profiles,
  Set<String> paymentHosts = const {'pay.fake.invalid'},
  PhotoPicker? photoPicker,
  AttachmentPicker? attachmentPicker,
  FakePaymentSheet? paymentSheet,
  DateTime? now,
  Map<String, Object> preferences = const {},
  SocialSignIn? social,
  VideoPlaybackFactory? videoPlayback,
  DeviceLocator? deviceLocator,
  FakePhoneLauncher? phones,
  PdfRenderer? pdfRenderer,
  List<SingleChildWidget> extraProviders = const [],
  Route<Object?>? Function(RouteSettings settings)? extraRoute,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  await initializeDateFormatting('fr_FR');
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final tokens = MemoryTokenStorage(signedIn ? Fixtures.token : null);
  final api = FakeApiClient(
    appHandler(handler, signedIn: signedIn, profiles: profiles),
    storage: tokens,
  );
  final router = TestRouter();
  final sharer = FakeFileSharer();
  final opener = FakeUrlOpener();
  final sheet = paymentSheet ?? FakePaymentSheet();
  final navigatorKey = GlobalKey<NavigatorState>();

  await tester.pumpWidget(
    IncomingLinks(
      navigatorKey: navigatorKey,
      child: MultiProvider(
        key: UniqueKey(),
        providers: [
          Provider<TokenStorage>.value(value: tokens),
          Provider<AppClock>.value(
            value: AppClock(read: () => now ?? Fixtures.today),
          ),
          Provider<ApiClient>.value(value: api),
          Provider<FileSharer>.value(value: sharer),
          Provider<MediaCache>.value(value: MemoryMediaCache()),
          Provider<UrlOpener>.value(value: opener),
          Provider<VideoPlaybackFactory>.value(
            value: videoPlayback ?? FakeVideoPlaybacks().call,
          ),
          Provider<PhoneLauncher>.value(value: phones ?? FakePhoneLauncher()),
          Provider<AuthPreferencesService>(
            create: (_) => AuthPreferencesService(),
          ),
          Provider<SocialSignIn>.value(value: social ?? FakeSocialSignIn()),
          Provider<PaymentSheet>.value(value: sheet),
          Provider<PdfRenderer>.value(value: pdfRenderer ?? FakePdfRenderer()),
          Provider<PhotoPicker>.value(value: photoPicker ?? FakePhotoPicker()),
          Provider<MapTiles>.value(value: blankTiles()),
          Provider<DeviceLocator>.value(
            value:
                deviceLocator ??
                FakeDeviceLocator(
                  const LocationUnavailable('Position indisponible.'),
                ),
          ),
          Provider<AttachmentPicker>.value(
            value: attachmentPicker ?? FakeAttachmentPicker(),
          ),
          Provider<PaymentRedirectPolicy>.value(
            value: PaymentRedirectPolicy(paymentHosts),
          ),
          ...dependentServices,
          ...extraProviders,
        ],
        child: MaterialApp(
          navigatorKey: navigatorKey,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          locale: const Locale('fr', 'FR'),
          supportedLocales: const [Locale('fr', 'FR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          initialRoute: location,
          onGenerateInitialRoutes: RouterManager.initialRoutes,
          onGenerateRoute: (settings) =>
              extraRoute?.call(settings) ??
              RouterManager.generateRoute(settings),
          navigatorObservers: [router],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: disableAnimations,
            ),
            child: EgBrightnessSync(child: child!),
          ),
        ),
      ),
    ),
  );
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

/// Livre un lien comme le fait la plateforme quand l'application est ouverte.
Future<void> receiveLink(WidgetTester tester, String location) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.navigation.name,
    SystemChannels.navigation.codec.encodeMethodCall(
      MethodCall('pushRouteInformation', {'location': location}),
    ),
    null,
  );
  await tester.pumpAndSettle();
}

/// Bouton de profil de l'en-tête : le libellé du profil actif dans la barre
/// de marque, ou le bouton d'icône de l'accueil SeBook (profil voyageur).
Finder profileButton(String label) => find.byElementPredicate((element) {
  final widget = element.widget;
  if (widget is Tooltip) {
    return widget.message == 'Changer de profil' &&
        label == AppProfile.traveler.label;
  }
  if (widget is! Text || widget.data != label) return false;
  var inside = false;
  element.visitAncestorElements((ancestor) {
    inside = ancestor.widget is ProfileMenuButton;
    return !inside;
  });
  return inside;
});
