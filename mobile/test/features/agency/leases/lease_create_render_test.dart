import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_action_args.dart';
import 'package:eguardimmo/features/agency/leases/screens/lease_create_screen.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/render_png.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';
import 'support/render_capture.dart';

const _unit = UnitOption(
  id: unitId,
  reference: 'A12',
  propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
  propertyName: 'Résidence Les Tilleuls',
  typeLabel: 'Appartement',
);

void main() {
  testWidgets('rendu des quatre étapes du nouveau contrat', (tester) async {
    await loadAppFonts();
    final server = LeasesApi()..page = apiEmptyPage();
    await openLeases(
      tester,
      server,
      path: RouteName.agencyLeaseForm,
      arguments: const LeaseFormArgs(unit: _unit),
      size: const Size(402, 874),
    );
    await captureScreen(tester, LeaseCreateScreen, 'AgBailNouveau');
    await tapAndSettle(tester, find.text('Continuer'));
    await tapAndSettle(tester, find.text('Choisir un locataire'));
    await tapAndSettle(tester, find.text('Awa Diallo').last);
    await captureScreen(tester, LeaseCreateScreen, 'AgBailNouveau_2');
    await tapAndSettle(tester, find.text('Continuer'));
    await enterInto(tester, '0,00', '650');
    await captureScreen(tester, LeaseCreateScreen, 'AgBailNouveau_3');
    await tapAndSettle(tester, find.text('Continuer'));
    await captureScreen(tester, LeaseCreateScreen, 'AgBailNouveau_4');
    expect(tester.takeException(), isNull);
  });
}
