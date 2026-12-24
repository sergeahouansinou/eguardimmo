import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/render_png.dart';
import 'support/leads_api.dart';
import 'support/leads_capture.dart';
import 'support/leads_harness.dart';

const phone = Size(402, 874);

void main() {
  testWidgets('rendu de la liste des leads', (tester) async {
    await loadAppFonts();
    await openLeads(tester, size: phone);
    await captureView(tester, 'AgLeads');
    await tester.tap(find.byTooltip('Filtrer par statut'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgLeads_filtre');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu de la fiche et de la feuille de réponse', (tester) async {
    await loadAppFonts();
    await openLead(
      tester,
      server: LeadsApi()
        ..detail = leadsFixture('detail_manual')
        ..leadId = manualLeadId,
      id: manualLeadId,
      size: phone,
    );
    await captureView(tester, 'AgLeadDetail');
    await tester.tap(find.text('Répondre au prospect'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgLeadDetail_repondre');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu du formulaire vide, en erreur et plein', (tester) async {
    await loadAppFonts();
    await openLeads(tester, route: RouteName.agencyLeadNew, size: phone);
    await captureView(tester, 'AgLeadNouveau');
    await tester.tap(find.text('Créer le lead'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgLeadNouveau_erreur');
    await tester.pumpAndSettle(const Duration(seconds: 4));
    await tester.tap(find.text('Sélectionner une propriété').first);
    await tester.pumpAndSettle();
    await captureView(tester, 'AgLeadNouveau_propriete');
    expect(tester.takeException(), isNull);
  });
}
