import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/routes/app_routes.dart';
import 'screens/devices_screen.dart';
import 'screens/display_screen.dart';
import 'screens/help_screen.dart';
import 'screens/privacy_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/security_screen.dart';
import 'screens/two_factor_screen.dart';
import 'services/account_service.dart';
import 'services/privacy_service.dart';
import 'viewmodels/devices_viewmodel.dart';
import 'viewmodels/privacy_viewmodel.dart';
import 'viewmodels/security_viewmodel.dart';

Widget? accountPage(String? name) => switch (name) {
  RouteName.accountProfile => const ProfileScreen(),
  RouteName.accountSecurity => _security(const SecurityScreen()),
  RouteName.accountTwoFactor => _security(const TwoFactorScreen()),
  RouteName.accountDevices => ChangeNotifierProvider(
    create: (context) =>
        DevicesViewModel(context.read<AccountService>())..load(),
    child: const DevicesScreen(),
  ),
  RouteName.accountPrivacy => ChangeNotifierProvider(
    create: (context) =>
        PrivacyViewModel(context.read<PrivacyService>())..load(),
    child: const PrivacyScreen(),
  ),
  RouteName.accountDisplay => const DisplayScreen(),
  RouteName.accountHelp => HelpScreen(config: AppConfig.current),
  _ => null,
};

Widget _security(Widget screen) => ChangeNotifierProvider(
  create: (context) =>
      SecurityViewModel(context.read<AccountService>())..load(),
  child: screen,
);
