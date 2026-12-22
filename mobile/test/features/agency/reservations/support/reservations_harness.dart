import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fixtures.dart';
import '../../../../helpers/harness.dart';
import 'reservations_api.dart';

final reservationsToday = DateTime(2026, 11, 22, 12);

/// Ouvre l'espace agence puis la page demandée, avec le serveur simulé des
/// réservations ; la date du jour est celle de la planche (22 nov. 2026).
Future<(Harness, ReservationsApi)> openReservations(
  WidgetTester tester, {
  ReservationsApi? server,
  String route = RouteName.agencyReservationsHome,
  Object? arguments,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final api = server ?? ReservationsApi();
  final app = await pumpApp(
    tester,
    handler: api.call,
    size: size,
    textScale: textScale,
    now: reservationsToday,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  if (arguments == null) {
    RouterManager.go(app.router.navigator!, route);
  } else {
    app.router.go(route, arguments: arguments);
  }
  await tester.pumpAndSettle();
  return (app, api);
}

Future<(Harness, ReservationsApi)> openReservation(
  WidgetTester tester, {
  ReservationsApi? server,
  String id = confirmedId,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) => openReservations(
  tester,
  server: server,
  route: RouteName.agencyReservation,
  arguments: ResourceArgs(id),
  size: size,
  textScale: textScale,
);

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
