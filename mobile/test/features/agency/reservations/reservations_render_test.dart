import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/render_png.dart';
import 'support/reservations_api.dart';
import 'support/reservations_capture.dart';
import 'support/reservations_harness.dart';

const phone = Size(402, 874);

void main() {
  testWidgets('rendu de la liste des réservations', (tester) async {
    await loadAppFonts();
    await openReservations(tester, size: phone);
    await captureView(tester, 'AgReservations');
    await tester.tap(find.byTooltip('Filtrer par statut'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgReservations_statut');
    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filtres'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgReservations_filtres');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu du calendrier', (tester) async {
    await loadAppFonts();
    await openReservations(
      tester,
      route: RouteName.agencyReservationCalendar,
      size: phone,
    );
    await captureView(tester, 'AgReservationCalendrier');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu de la saisie vide puis remplie avec devis', (
    tester,
  ) async {
    await loadAppFonts();
    await openReservations(
      tester,
      route: RouteName.agencyReservationNew,
      size: phone,
    );
    await captureView(tester, 'AgReservationNouvelle');
    await tester.enterText(find.byType(TextField).at(0), 'Aïcha');
    await tester.enterText(find.byType(TextField).at(1), 'Bamba');
    await tester.enterText(
      find.byType(TextField).at(2),
      'aicha.bamba@example.com',
    );
    await tester.tap(find.text('Ce week-end'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgReservationNouvelle_devis');
    await tester.tap(find.text('Créer la réservation'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgReservationNouvelle_cree');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu de la saisie en erreur', (tester) async {
    await loadAppFonts();
    await openReservations(
      tester,
      route: RouteName.agencyReservationNew,
      size: phone,
    );
    await tester.tap(find.text('Créer la réservation'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgReservationNouvelle_erreur');
    expect(tester.takeException(), isNull);
  });

  testWidgets('rendu des fiches', (tester) async {
    await loadAppFonts();
    for (final (id, name) in [
      (confirmedId, 'AgReservationDetail'),
      (pendingAgencyId, 'AgReservationDetail_attente'),
      (cancelledId, 'AgReservationDetail_annulee'),
    ]) {
      await openReservation(tester, id: id, size: phone);
      await captureView(tester, name);
    }
    await openReservation(tester, size: phone);
    await tester.tap(find.text('Annuler la réservation'));
    await tester.pumpAndSettle();
    await captureView(tester, 'AgReservationDetail_annuler');
    expect(tester.takeException(), isNull);
  });
}
