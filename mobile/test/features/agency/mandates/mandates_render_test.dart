import 'package:eguardimmo/features/agency/kit/kit_overlays.dart';
import 'package:eguardimmo/features/agency/mandates/widgets/mandate_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/render_png.dart';
import 'support/mandates_api.dart';
import 'support/mandates_capture.dart';
import 'support/mandates_harness.dart';

Future<void> goTab(WidgetTester tester, String label) async {
  final tab = find.descendant(
    of: find.byType(MandateTabs),
    matching: find.text(label),
  );
  await tester.ensureVisible(tab);
  await tester.tap(tab);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rendu de la liste des mandats et de la feuille de création', (
    tester,
  ) async {
    await loadAppFonts();
    await openMandates(tester, size: const Size(402, 874));
    await captureView(tester, 'AgMandats');
    await tester.tap(find.byTooltip('Nouveau mandat'));
    await tester.pumpAndSettle();
    expect(find.text('Nouveau mandat de gestion'), findsOneWidget);
    await captureView(tester, 'AgMandats_nouveau');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu de la fiche mandat sur ses quatre onglets', (
    tester,
  ) async {
    await loadAppFonts();
    final server = MandatesApi()
      ..endRequest = mandatesFixture('end_request_pending')
      ..library = mandatesFixture('library_pending');
    await openMandate(tester, server: server, size: const Size(402, 874));
    await captureView(tester, 'AgMandatDetail');
    await goTab(tester, 'Logements');
    await captureView(tester, 'AgMandatDetail_logements');
    await goTab(tester, 'Documents');
    await captureView(tester, 'AgMandatDetail_documents');
    await goTab(tester, 'Historique');
    await captureView(tester, 'AgMandatDetail_historique');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu des feuilles de la fiche', (tester) async {
    await loadAppFonts();
    for (final (row, name) in [
      ('Renouveler le mandat', 'renouveler'),
      ('Mettre fin au mandat', 'fin'),
      ('Modifier les conditions (avenant)', 'conditions'),
    ]) {
      await openMandate(
        tester,
        server: MandatesApi(),
        size: const Size(402, 874),
      );
      await tester.scrollUntilVisible(
        find.text(row),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(row));
      await tester.pumpAndSettle();
      expect(find.byType(KitSheetBody), findsOneWidget, reason: name);
      await captureView(tester, 'AgMandatDetail_$name');
      expect(tester.takeException(), isNull, reason: name);
    }
  });
}
