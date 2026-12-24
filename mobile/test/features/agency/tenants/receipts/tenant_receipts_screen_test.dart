import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/money/rent/rent_route_names.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/agency_people_api.dart';
import '../../../../helpers/agency_people_harness.dart';
import '../../../../helpers/agency_tenant_tools_harness.dart' show topRoute;
import '../../../../helpers/agency_tenants_api.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/harness.dart';

Future<(Harness, PeopleApi)> _open(
  WidgetTester tester, {
  PeopleApi? server,
  void Function(PeopleApi server)? arrange,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final api = server ?? TenantsApi();
  final (app, _) = await openPeople(
    tester,
    path: RouteName.agencyTenantsHome,
    server: api,
    size: size,
    textScale: textScale,
  );
  arrange?.call(api);
  await tapLabel(tester, 'Camille Hernandez');
  await tapLabel(tester, 'Quittances');
  return (app, api);
}

Future<void> _menu(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Actions pour AV-2026-0001'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('liste : numéro, état, montant dû et filtre actif', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Quittances'), findsWidgets);
    expect(find.text('AV-2026-0001'), findsOneWidget);
    expect(find.text('Impayée'), findsOneWidget);
    expect(find.text('Toutes'), findsOneWidget);
    expect(find.textContaining('350'), findsWidgets);
  });

  testWidgets('filtre Payées : état vide avec message exact', (tester) async {
    await _open(tester);
    await tapLabel(tester, 'Toutes');
    await tapLabel(tester, 'Payées');
    expect(
      find.text('Aucune quittance ne correspond à ce filtre.'),
      findsOneWidget,
    );
    expect(find.text('AV-2026-0001'), findsNothing);
  });

  testWidgets('filtre Impayées : la quittance reste affichée', (tester) async {
    await _open(tester);
    await tapLabel(tester, 'Toutes');
    await tapLabel(tester, 'Impayées');
    expect(find.text('AV-2026-0001'), findsOneWidget);
  });

  testWidgets('feuille d’actions d’une quittance impayée', (tester) async {
    await _open(tester);
    await _menu(tester);
    expect(find.text('Voir l’appel de loyer'), findsOneWidget);
    expect(find.text('Ajouter un paiement'), findsOneWidget);
    expect(find.text('Marquer comme soldé'), findsOneWidget);
    expect(find.text('Historique des paiements'), findsOneWidget);
    expect(find.text('Historique des relances'), findsOneWidget);
  });

  testWidgets('Marquer comme soldé ouvre l’enregistrement du paiement', (
    tester,
  ) async {
    await _open(tester);
    await _menu(tester);
    await tapLabel(tester, 'Marquer comme soldé');
    expect(topRoute(tester), RentRoutes.newPayment);
  });

  testWidgets('relances : historique puis relance envoyée une fois', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _menu(tester);
    await tapLabel(tester, 'Historique des relances');
    expect(find.text('Relancer le locataire'), findsOneWidget);
    await tapLabel(tester, 'Relancer le locataire');
    final post = writesOf(app).single;
    expect(post.path, '/org/$agencyOrgId/recovery/reminders');
    expect(post.headers!['Idempotency-Key'], isNotEmpty);
    expect(find.text('Relance envoyée'), findsWidgets);
  });

  testWidgets('comptable : pas de relance possible', (tester) async {
    await _open(
      tester,
      server: TenantsApi()..roles = 'agency/roles_accountant',
    );
    await _menu(tester);
    await tapLabel(tester, 'Historique des relances');
    expect(find.text('Relancer le locataire'), findsNothing);
  });

  testWidgets('échec de chargement : message et reprise', (tester) async {
    await _open(
      tester,
      arrange: (server) => server.script['GET /rent/installments'] = [
        apiProblem('agency/problem_role_forbidden', status: 403),
      ],
    );
    expect(find.text('Réessayer'), findsOneWidget);
    await tapLabel(tester, 'Réessayer');
    expect(find.text('AV-2026-0001'), findsOneWidget);
  });
}
