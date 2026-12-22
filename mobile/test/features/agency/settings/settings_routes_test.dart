import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/settings/settings_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reconnaît le hub et les six sections', () {
    for (final name in [
      RouteName.agencySettings,
      RouteName.agencySettingsGeneral,
      RouteName.agencySettingsBilling,
      RouteName.agencySettingsCharges,
      RouteName.agencySettingsDeposit,
      RouteName.agencySettingsIrl,
      RouteName.agencySettingsNotifications,
    ]) {
      expect(agencySettingsPage(name, null), isNotNull, reason: name);
    }
  });

  test('ignore les autres routes', () {
    expect(agencySettingsPage(RouteName.agencyTransfer, null), isNull);
    expect(agencySettingsPage('/inconnue', null), isNull);
    expect(agencySettingsPage(null, null), isNull);
  });
}
