import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'support/reservations_api.dart';
import 'support/reservations_harness.dart';

Future<(Harness, ReservationsApi)> openCalendar(
  WidgetTester tester, {
  ReservationsApi? server,
}) => openReservations(
  tester,
  server: server,
  route: RouteName.agencyReservationCalendar,
);

void main() {
  testWidgets('le calendrier montre le mois, la légende et le jour du jour', (
    tester,
  ) async {
    await openCalendar(tester);
    expect(find.text('Calendrier'), findsOneWidget);
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('4 séjours ce mois'), findsOneWidget);
    expect(find.text('dim. 22 nov.'), findsOneWidget);
    expect(find.text('1 séjour'), findsWidgets);
    expect(find.text('Aïcha'), findsOneWidget);
    expect(find.text('Studio meublé Boissy'), findsOneWidget);
    expect(find.text('Yanis'), findsNothing);
  });

  testWidgets('choisir un jour liste ses séjours', (tester) async {
    await openCalendar(tester);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^20 nov\.')));
    await tester.pumpAndSettle();
    expect(find.text('Yanis'), findsOneWidget);
    expect(find.text('Aïcha'), findsNothing);
    expect(find.text('ven. 20 nov.'), findsOneWidget);
  });

  testWidgets('un jour libre affiche l’état vide', (tester) async {
    await openCalendar(tester);
    await tester.tap(find.bySemanticsLabel(RegExp(r'^2 nov\.')));
    await tester.pumpAndSettle();
    expect(find.text('Aucune réservation ce jour'), findsOneWidget);
    expect(
      find.text('Choisissez un autre jour dans le calendrier.'),
      findsOneWidget,
    );
  });

  testWidgets('les flèches changent de mois et Aujourd’hui revient', (
    tester,
  ) async {
    await openCalendar(tester);
    await tester.tap(find.byTooltip('Mois suivant'));
    await tester.pumpAndSettle();
    expect(find.text('Décembre 2026'), findsOneWidget);
    expect(find.text('3 séjours ce mois'), findsOneWidget);
    await tester.tap(find.byTooltip('Mois précédent'));
    await tester.tap(find.byTooltip('Mois précédent'));
    await tester.pumpAndSettle();
    expect(find.text('Octobre 2026'), findsOneWidget);
    expect(find.text('0 séjour ce mois'), findsOneWidget);
    await tester.tap(find.byTooltip('Revenir à aujourd’hui'));
    await tester.pumpAndSettle();
    expect(find.text('Novembre 2026'), findsOneWidget);
    expect(find.text('dim. 22 nov.'), findsOneWidget);
  });

  testWidgets('toucher un séjour ouvre la fiche puis recharge la liste', (
    tester,
  ) async {
    final (app, api) = await openCalendar(tester);
    await tapText(tester, 'Aïcha');
    expect(app.router.current.name, RouteName.agencyReservation);
    final before = api.reads.where((c) => c.path.endsWith('/bookings')).length;
    app.router.navigator!.pop();
    await tester.pumpAndSettle();
    expect(
      api.reads.where((c) => c.path.endsWith('/bookings')).length,
      greaterThan(before),
    );
  });

  testWidgets('un calendrier en panne propose de réessayer', (tester) async {
    final server = ReservationsApi();
    server.script['GET /bookings'] = [
      reservationsFixture('list'),
      networkFailure(),
    ];
    await openCalendar(tester, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('Novembre 2026'), findsOneWidget);
  });

  testWidgets('aucun débordement à 320 px et texte à 200 %', (tester) async {
    await openReservations(
      tester,
      route: RouteName.agencyReservationCalendar,
      size: const Size(320, 2400),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Novembre 2026'), findsOneWidget);
  });
}
