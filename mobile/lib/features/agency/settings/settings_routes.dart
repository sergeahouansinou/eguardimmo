import 'package:flutter/widgets.dart';

import '../../../core/routes/app_routes.dart';
import '../../profiles/widgets/profile_route_gate.dart';
import '../widgets/agency_gate.dart';
import 'screens/billing_screen.dart';
import 'screens/charges_screen.dart';
import 'screens/deposit_screen.dart';
import 'screens/general_screen.dart';
import 'screens/irl_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/settings_hub_screen.dart';
import 'widgets/settings_scope.dart';

Widget? agencySettingsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencySettings => _gated(
    const SettingsHubScreen(),
    withOffer: true,
  ),
  RouteName.agencySettingsGeneral => _gated(const GeneralScreen()),
  RouteName.agencySettingsBilling => _gated(const BillingScreen()),
  RouteName.agencySettingsCharges => _gated(const ChargesScreen()),
  RouteName.agencySettingsDeposit => _gated(const DepositScreen()),
  RouteName.agencySettingsIrl => _gated(const IrlScreen()),
  RouteName.agencySettingsNotifications => _gated(const NotificationsScreen()),
  _ => null,
};

Widget _gated(Widget screen, {bool withOffer = false}) => ProfileRouteGate(
  builder: (_) => AgencyGate(
    builder: (_, organization) => SettingsScope(
      organization: organization,
      withOffer: withOffer,
      child: screen,
    ),
  ),
);
