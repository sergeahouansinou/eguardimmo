import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../features/account/services/account_service.dart';
import '../../features/account/services/appearance_service.dart';
import '../../features/account/services/privacy_service.dart';
import '../../features/account/viewmodels/appearance_viewmodel.dart';
import '../../features/agency/campaigns/campaigns_providers.dart';
import '../../features/agency/home/services/agency_home_service.dart';
import '../../features/agency/organization/organization_providers.dart';
import '../../features/agency/recovery/services/recovery_service.dart';
import '../../features/agency/services/agency_access_service.dart';
import '../../features/agency/services/agency_maintenance_service.dart';
import '../../features/agency/services/agency_service.dart';
import '../../features/agency/subscription/subscription_providers.dart';
import '../../features/agency/team/team_providers.dart';
import '../../features/agency/tenants/services/tenants_service.dart';
import '../../features/auth/services/auth_preferences_service.dart';
import '../../features/auth/services/auth_service.dart';
import '../../features/auth/services/social_sign_in.dart';
import '../../features/auth/viewmodels/auth_preferences_viewmodel.dart';
import '../../features/auth/viewmodels/session_viewmodel.dart';
import '../../features/messages/models/messaging_scope.dart';
import '../../features/messages/services/threads_service.dart';
import '../../features/messages/viewmodels/thread_list_viewmodel.dart';
import '../../features/notifications/services/notifications_service.dart';
import '../../features/notifications/viewmodels/unread_count_viewmodel.dart';
import '../../features/owner/services/owner_service.dart';
import '../../features/owner/viewmodels/owner_access_viewmodel.dart';
import '../../features/profiles/models/profile_space.dart';
import '../../features/profiles/services/profiles_service.dart';
import '../../features/profiles/viewmodels/profiles_viewmodel.dart';
import '../../features/sebook/services/agencies_service.dart';
import '../../features/sebook/services/bookings_service.dart';
import '../../features/sebook/services/device_locator.dart';
import '../../features/sebook/services/listing_map_service.dart';
import '../../features/sebook/services/map_tiles.dart';
import '../../features/sebook/services/marketplace_service.dart';
import '../../features/sebook/services/videos_service.dart';
import '../../features/sebook/viewmodels/bookings_viewmodel.dart';
import '../../features/sebook/viewmodels/explore_viewmodel.dart';
import '../../features/sebook/viewmodels/favorites_viewmodel.dart';
import '../../features/sebook/viewmodels/map_viewmodel.dart';
import '../../features/sebook/viewmodels/place_search_viewmodel.dart';
import '../../features/sebook/viewmodels/videos_viewmodel.dart';
import '../../features/sebook/widgets/video/video_playback.dart';
import '../../features/support/services/support_service.dart';
import '../../features/tenant/services/tenant_leases_service.dart';
import '../../features/tenant/services/tenant_maintenance_service.dart';
import '../../features/tenant/services/tenant_payments_service.dart';
import '../../features/tenant/services/tenant_rent_service.dart';
import '../documents/pdf_renderer.dart';
import '../media/media_cache.dart';
import '../media/media_repository.dart';
import '../security/payment_redirect_policy.dart';
import '../security/pinned_transport.dart';
import '../services/api_client.dart';
import '../services/app_clock.dart';
import '../services/attachment_picker.dart';
import '../services/file_sharer.dart';
import '../services/local_traces.dart';
import '../services/payment_sheet.dart';
import '../services/phone_launcher.dart';
import '../services/photo_picker.dart';
import '../services/token_storage.dart';
import '../services/url_opener.dart';
import 'app_config.dart';

final List<SingleChildWidget> providers = [
  ...independentServices,
  ...dependentServices,
  ...organizationProviders,
  ...teamProviders,
  ...subscriptionProviders,
  ...campaignsProviders,
];

final List<SingleChildWidget> independentServices = [
  Provider<TokenStorage>(create: (_) => SecureTokenStorage()),
  Provider<AppClock>(create: (_) => const AppClock()),
  Provider<FileSharer>(create: (_) => FileSharer()),
  Provider<MediaCache>(create: (_) => MediaCache()),
  Provider<PdfRenderer>(create: (_) => PdfRenderer()),
  Provider<PhotoPicker>(create: (_) => PhotoPicker()),
  Provider<MapTiles>(
    create: (_) => MapTiles(
      urlTemplate: AppConfig.current.mapTileUrl,
      attribution: AppConfig.current.mapAttribution,
    ),
  ),
  Provider<DeviceLocator>(create: (_) => const DeviceLocator()),
  Provider<AttachmentPicker>(create: (_) => AttachmentPicker()),
  Provider<UrlOpener>(create: (_) => const UrlOpener()),
  Provider<VideoPlaybackFactory>.value(value: networkVideoPlayback),
  Provider<PhoneLauncher>(create: (_) => const PhoneLauncher()),
  Provider<SocialSignIn>(
    create: (_) => PlatformSocialSignIn(AppConfig.current),
  ),
  Provider<AuthPreferencesService>(create: (_) => AuthPreferencesService()),
  Provider<PaymentSheet>(create: (_) => const PaymentSheet()),
  Provider<PaymentRedirectPolicy>(
    create: (_) => PaymentRedirectPolicy(AppConfig.current.paymentHosts),
  ),
  Provider<ApiClient>(
    create: (context) => ApiClient(
      baseUrl: AppConfig.current.apiBaseUrl,
      tokenStorage: context.read<TokenStorage>(),
      requireHttps: AppConfig.current.requiresHttps(),
      dio: PinnedTransport.dio(AppConfig.current),
    ),
  ),
];

/// L'ordre compte : un provider ne peut lire que ceux déclarés avant lui.
final List<SingleChildWidget> dependentServices = [
  // Session
  ProxyProvider2<ApiClient, TokenStorage, AuthService>(
    update: (_, api, tokens, _) =>
        AuthService(api, tokens, deviceName: _deviceLabel()),
  ),
  ChangeNotifierProxyProvider<AuthService, SessionViewModel>(
    create: (context) {
      final session = SessionViewModel(context.read<AuthService>());
      context.read<ApiClient>().onSessionExpired = session.expire;
      return session..bootstrap();
    },
    update: (_, _, session) => session!,
  ),
  ProxyProvider<SessionViewModel, LocalTraces>(
    lazy: false,
    create: (_) => LocalTraces(),
    update: (_, session, traces) => traces!..bind(session.state),
  ),
  ChangeNotifierProvider<AuthPreferencesViewModel>(
    create: (context) => AuthPreferencesViewModel(
      context.read<AuthPreferencesService>(),
      context.read<ApiClient>(),
    )..load(),
  ),
  ChangeNotifierProvider<AppearanceViewModel>(
    create: (_) => AppearanceViewModel(AppearanceService())..load(),
  ),
  ProxyProvider3<ApiClient, MediaCache, SessionViewModel, MediaRepository>(
    create: (context) =>
        MediaRepository(context.read<ApiClient>(), context.read<MediaCache>()),
    update: (_, _, _, session, repository) =>
        repository!..bind(session.user?.id),
  ),
  // Profils
  ProxyProvider<ApiClient, ProfilesService>(
    update: (_, api, _) => ProfilesService(api),
  ),
  ChangeNotifierProxyProvider2<
    ProfilesService,
    SessionViewModel,
    ProfilesViewModel
  >(
    create: (context) => ProfilesViewModel(context.read<ProfilesService>()),
    update: (_, _, session, viewModel) => viewModel!..bind(session.user?.id),
  ),
  // Sebook
  ProxyProvider<ApiClient, MarketplaceService>(
    update: (_, api, _) => MarketplaceService(api),
  ),
  ProxyProvider<ApiClient, AgenciesService>(
    update: (_, api, _) => AgenciesService(api),
  ),
  ProxyProvider<ApiClient, BookingsService>(
    update: (_, api, _) => BookingsService(api),
  ),
  ChangeNotifierProxyProvider<MarketplaceService, ExploreViewModel>(
    create: (context) =>
        ExploreViewModel(context.read<MarketplaceService>())..load(),
    update: (_, _, viewModel) => viewModel!,
  ),
  ProxyProvider<ApiClient, ListingMapService>(
    update: (_, api, _) => ListingMapService(api),
  ),
  ChangeNotifierProxyProvider2<ListingMapService, DeviceLocator, MapViewModel>(
    create: (context) => MapViewModel(
      context.read<ListingMapService>(),
      context.read<DeviceLocator>(),
    ),
    update: (_, _, _, viewModel) => viewModel!,
  ),
  ChangeNotifierProxyProvider<MarketplaceService, PlaceSearchViewModel>(
    create: (context) =>
        PlaceSearchViewModel(context.read<MarketplaceService>()),
    update: (_, _, viewModel) => viewModel!,
  ),
  ChangeNotifierProxyProvider2<
    MarketplaceService,
    SessionViewModel,
    FavoritesViewModel
  >(
    create: (context) => FavoritesViewModel(context.read<MarketplaceService>()),
    update: (_, _, session, viewModel) => viewModel!..bind(session.user?.id),
  ),
  ProxyProvider<ApiClient, VideosService>(
    update: (_, api, _) => VideosService(api),
  ),
  ChangeNotifierProxyProvider2<
    VideosService,
    SessionViewModel,
    VideosViewModel
  >(
    create: (context) => VideosViewModel(context.read<VideosService>()),
    update: (_, _, session, viewModel) =>
        viewModel!..useAccount(session.user?.id),
  ),
  ChangeNotifierProxyProvider2<
    BookingsService,
    SessionViewModel,
    BookingsViewModel
  >(
    create: (context) => BookingsViewModel(context.read<BookingsService>()),
    update: (_, _, session, viewModel) => viewModel!..bind(session.user?.id),
  ),
  // Messagerie
  ProxyProvider<ApiClient, ThreadsService>(
    update: (_, api, _) => ThreadsService(api),
  ),
  ChangeNotifierProxyProvider3<
    ThreadsService,
    SessionViewModel,
    ProfilesViewModel,
    ThreadListViewModel
  >(
    create: (context) => ThreadListViewModel(context.read<ThreadsService>()),
    update: (_, _, session, profiles, viewModel) {
      final userId = session.user?.id;
      final scope = userId == null
          ? null
          : MessagingScope.of(ProfileSpace.of(profiles.active));
      return viewModel!
        ..useScope(scope)
        ..bind(scope == null ? null : '$userId|${scope.key}');
    },
  ),
  // Support
  ProxyProvider<ApiClient, SupportService>(
    update: (_, api, _) => SupportService(api),
  ),
  // Locataire
  ProxyProvider<ApiClient, TenantRentService>(
    update: (_, api, _) => TenantRentService(api),
  ),
  ProxyProvider<ApiClient, TenantPaymentsService>(
    update: (_, api, _) => TenantPaymentsService(api),
  ),
  ProxyProvider<ApiClient, TenantLeasesService>(
    update: (_, api, _) => TenantLeasesService(api),
  ),
  ProxyProvider<ApiClient, TenantMaintenanceService>(
    update: (_, api, _) => TenantMaintenanceService(api),
  ),
  // Propriétaire
  ProxyProvider<ApiClient, OwnerService>(
    update: (_, api, _) => OwnerService(api),
  ),
  ChangeNotifierProxyProvider2<
    OwnerService,
    SessionViewModel,
    OwnerAccessViewModel
  >(
    create: (context) => OwnerAccessViewModel(
      context.read<OwnerService>(),
      userId: context.read<SessionViewModel>().user?.id,
    ),
    update: (_, service, session, previous) =>
        previous != null && previous.userId == session.user?.id
        ? previous
        : OwnerAccessViewModel(service, userId: session.user?.id),
  ),
  // Agence
  ProxyProvider<ApiClient, AgencyService>(
    update: (_, api, _) => AgencyService(api),
  ),
  ProxyProvider<ApiClient, AgencyHomeService>(
    update: (_, api, _) => AgencyHomeService(api),
  ),
  ProxyProvider<ApiClient, AgencyMaintenanceService>(
    update: (_, api, _) => AgencyMaintenanceService(api),
  ),
  ProxyProvider<ApiClient, AgencyAccessService>(
    update: (_, api, _) => AgencyAccessService(api),
  ),
  // Compte
  ProxyProvider<ApiClient, AccountService>(
    update: (_, api, _) => AccountService(api),
  ),
  ProxyProvider<ApiClient, PrivacyService>(
    update: (_, api, _) => PrivacyService(api),
  ),
  // Notifications
  ProxyProvider<ApiClient, NotificationsService>(
    update: (_, api, _) => NotificationsService(api),
  ),
  ChangeNotifierProxyProvider2<
    NotificationsService,
    SessionViewModel,
    UnreadCountViewModel
  >(
    create: (context) =>
        UnreadCountViewModel(context.read<NotificationsService>()),
    update: (_, _, session, viewModel) => viewModel!..bind(session.user?.id),
  ),
  ProxyProvider<ApiClient, TenantsService>(
    update: (_, api, _) => TenantsService(api),
  ),
  ProxyProvider<ApiClient, RecoveryService>(
    update: (_, api, _) => RecoveryService(api),
  ),
];

String _deviceLabel() => switch (defaultTargetPlatform) {
  TargetPlatform.iOS => 'eGuardImmo iOS',
  TargetPlatform.android => 'eGuardImmo Android',
  _ => 'eGuardImmo mobile',
};
