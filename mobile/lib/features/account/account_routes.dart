import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/routes/app_routes.dart';
import '../notifications/services/notifications_service.dart';
import 'screens/about_screen.dart';
import 'screens/account_deletion_screen.dart';
import 'screens/country_screen.dart';
import 'screens/devices_screen.dart';
import 'screens/display_screen.dart';
import 'screens/help_screen.dart';
import 'screens/password_screen.dart';
import 'screens/privacy_screen.dart';
import 'screens/profile_edit_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/security_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/space_choice_screen.dart';
import 'screens/two_factor_screen.dart';
import 'services/account_service.dart';
import 'services/consent_service.dart';
import 'services/privacy_service.dart';
import 'viewmodels/consent_viewmodel.dart';
import 'viewmodels/devices_viewmodel.dart';
import 'viewmodels/privacy_viewmodel.dart';
import 'viewmodels/security_viewmodel.dart';

Widget? accountPage(String? name) => switch (name) {
  RouteName.accountProfile => const ProfileScreen(),
  RouteName.accountSecurity => _security(const SecurityScreen()),
  RouteName.accountPassword => _security(const PasswordScreen()),
  RouteName.accountTwoFactor => _security(const TwoFactorScreen()),
  RouteName.accountDevices => ChangeNotifierProvider(
    create: (context) =>
        DevicesViewModel(context.read<AccountService>())..load(),
    child: const DevicesScreen(),
  ),
  RouteName.accountPrivacy => MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (context) =>
            PrivacyViewModel(context.read<PrivacyService>())..load(),
      ),
      ChangeNotifierProvider(
        create: (context) => ConsentViewModel(
          ConsentService(context.read<NotificationsService>()),
        )..load(),
      ),
    ],
    child: const PrivacyScreen(),
  ),
  RouteName.accountDeletion => const AccountDeletionScreen(),
  RouteName.accountProfileEdit => const ProfileEditScreen(),
  RouteName.accountSettings => const SettingsScreen(),
  RouteName.accountCountry => const CountryScreen(),
  RouteName.accountAbout => const AboutScreen(),
  RouteName.spaceChoice => const SpaceChoiceScreen(),
  RouteName.accountDisplay => const DisplayScreen(),
  RouteName.accountHelp => HelpScreen(config: AppConfig.current),
  _ => null,
};

Widget _security(Widget screen) => ChangeNotifierProvider(
  create: (context) =>
      SecurityViewModel(context.read<AccountService>())..load(),
  child: screen,
);
