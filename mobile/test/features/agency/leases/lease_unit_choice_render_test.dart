import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/leases/screens/lease_unit_choice_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/render_png.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';
import 'support/render_capture.dart';

void main() {
  testWidgets('rendu du choix du logement', (tester) async {
    await loadAppFonts();
    final server = LeasesApi();
    server.script['GET /properties'] = [
      apiFixture('agency/leases/unit_choice_properties'),
    ];
    server.script['GET /units'] = [
      apiFixture('agency/leases/unit_choice_units'),
    ];
    server.script['GET /leases/occupancy'] = [
      apiFixture('agency/leases/unit_choice_occupancy'),
    ];
    await openLeases(
      tester,
      server,
      path: RouteName.agencyLeaseUnitChoice,
      size: const Size(402, 1500),
    );
    await captureScreen(tester, LeaseUnitChoiceScreen, 'AgBailChoixUnite');
    expect(tester.takeException(), isNull);
  });
}
