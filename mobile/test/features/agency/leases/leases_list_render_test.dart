import 'package:eguardimmo/features/agency/kit/kit_controls.dart';
import 'package:eguardimmo/features/agency/leases/screens/leases_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/render_png.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';
import 'support/render_capture.dart';

void main() {
  testWidgets('rendu de la liste des contrats et de sa feuille de filtres', (
    tester,
  ) async {
    await loadAppFonts();
    final server = LeasesApi()
      ..page = apiFixture('agency/leases/list_page')
      ..pageNext = apiEmptyPage();
    await openLeases(tester, server, size: const Size(402, 874));
    await captureScreen(tester, LeasesScreen, 'AgBaux');
    await tapAndSettle(tester, find.byType(KitStatusSelect));
    await captureScreen(tester, LeasesScreen, 'AgBaux_menu');
    await tapAndSettle(tester, find.byType(PopupMenuItem<int>).first);
    await tapAndSettle(tester, find.byTooltip('Filtres'));
    await captureScreen(tester, LeasesScreen, 'AgBaux_filtres');
    expect(tester.takeException(), isNull);
  });
}
