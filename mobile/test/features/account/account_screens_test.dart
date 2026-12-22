import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'security_backend.dart';

void main() {
  for (final route in [
    RouteName.accountProfile,
    RouteName.accountDisplay,
    RouteName.accountHelp,
    RouteName.accountNotificationPrefs,
  ]) {
    testWidgets('aucun débordement à 320 px, texte agrandi : $route', (
      tester,
    ) async {
      await openAccount(
        tester,
        route,
        SecurityBackend(),
        size: const Size(320, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
