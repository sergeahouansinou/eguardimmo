import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/routes/app_routes.dart';
import '../../core/services/api_client.dart';
import '../auth/viewmodels/session_viewmodel.dart';
import '../notifications/services/notifications_service.dart';
import '../tenant/services/tenant_leases_service.dart';
import '../tenant/services/tenant_payments_service.dart';
import '../tenant/services/tenant_rent_service.dart';
import 'screens/about_screen.dart';
import 'screens/account_deletion_screen.dart';
import 'screens/booking_history_screen.dart';
import 'screens/bookings_to_pay_screen.dart';
import 'screens/country_screen.dart';
import 'screens/devices_screen.dart';
import 'screens/display_screen.dart';
import 'screens/help_screen.dart';
import 'screens/password_screen.dart';
import 'screens/payments_screen.dart';
import 'screens/privacy_screen.dart';
import 'screens/profile_edit_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/security_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/space_choice_screen.dart';
import 'screens/two_factor_screen.dart';
import 'screens/visit_history_screen.dart';
import 'services/account_service.dart';
import 'services/consent_service.dart';
import 'services/privacy_service.dart';
import 'services/visit_history_service.dart';
import 'viewmodels/consent_viewmodel.dart';
import 'viewmodels/deletion_viewmodel.dart';
import 'viewmodels/devices_viewmodel.dart';
import 'viewmodels/payment_history_viewmodel.dart';
import 'viewmodels/privacy_viewmodel.dart';
import 'viewmodels/security_viewmodel.dart';
import 'viewmodels/visit_history_viewmodel.dart';

Widget? accountPage(String? name) => switch (name) {
  RouteName.accountProfile => const ProfileScreen(),
  RouteName.accountSecurity => _security(const SecurityScreen()),
  RouteName.accountPassword => _security(const PasswordScreen()),
  RouteName.accountTwoFactor => _security(const TwoFactorScreen()),
  RouteName.accountDevices =>
    ChangeNotifierProxyProvider<SessionViewModel, DevicesViewModel>(
      create: (context) => DevicesViewModel(context.read<AccountService>()),
      update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      child: const DevicesScreen(),
    ),
  RouteName.accountPrivacy => MultiProvider(
    providers: [
      ChangeNotifierProxyProvider<SessionViewModel, PrivacyViewModel>(
        create: (context) => PrivacyViewModel(context.read<PrivacyService>()),
        update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      ),
      ChangeNotifierProxyProvider<SessionViewModel, ConsentViewModel>(
        create: (context) {
          final session = context.read<SessionViewModel>();
          return ConsentViewModel(
            ConsentService(
              context.read<NotificationsService>(),
              accountId: () => session.user?.id,
            ),
          );
        },
        update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      ),
    ],
    child: const PrivacyScreen(),
  ),
  RouteName.accountDeletion =>
    ChangeNotifierProxyProvider<SessionViewModel, DeletionViewModel>(
      create: (context) => DeletionViewModel(context.read<AccountService>()),
      update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      child: const AccountDeletionScreen(),
    ),
  RouteName.accountProfileEdit => const ProfileEditScreen(),
  RouteName.accountSettings => const SettingsScreen(),
  RouteName.accountCountry => const CountryScreen(),
  RouteName.accountAbout => const AboutScreen(),
  RouteName.accountPayments =>
    ChangeNotifierProxyProvider<SessionViewModel, PaymentHistoryViewModel>(
      create: (context) => PaymentHistoryViewModel(
        context.read<TenantPaymentsService>(),
        context.read<TenantRentService>(),
        context.read<TenantLeasesService>(),
      ),
      update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      child: const PaymentsScreen(),
    ),
  RouteName.accountBookingHistory => const BookingHistoryScreen(),
  RouteName.accountBookingsToPay => const BookingsToPayScreen(),
  RouteName.accountVisitHistory =>
    ChangeNotifierProxyProvider<SessionViewModel, VisitHistoryViewModel>(
      create: (context) =>
          VisitHistoryViewModel(VisitHistoryService(context.read<ApiClient>())),
      update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      child: const VisitHistoryScreen(),
    ),
  RouteName.spaceChoice => const SpaceChoiceScreen(),
  RouteName.accountDisplay => const DisplayScreen(),
  RouteName.accountHelp => HelpScreen(config: AppConfig.current),
  _ => null,
};

Widget _security(Widget screen) =>
    ChangeNotifierProxyProvider<SessionViewModel, SecurityViewModel>(
      create: (context) => SecurityViewModel(context.read<AccountService>()),
      update: (_, session, viewModel) => viewModel!..bind(session.user?.id),
      child: screen,
    );
