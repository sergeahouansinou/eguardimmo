import 'dart:async';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/kit/kit_fields.dart';
import 'package:eguardimmo/features/agency/tenants/models/opening_balance_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/agency_api.dart';
import '../../../../helpers/agency_people_api.dart';
import '../../../../helpers/agency_tenant_tools_harness.dart';
import '../../../../helpers/api_fixtures.dart';
import '../../../../helpers/harness.dart';
import '../../../../helpers/wheel.dart';

const _leaseProperty = '01a24d16-88e2-70c7-8822-c3660b07f14c';

Finder _field(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

Future<(Harness, ToolsApi)> _open(
  WidgetTester tester, {
  ToolsApi? server,
  void Function(ToolsApi server)? arrange,
  Size size = const Size(390, 3600),
  double textScale = 1,
}) async {
  final (app, api) = await openTools(
    tester,
    path: RouteName.agencyTenant,
    arguments: const ResourceArgs(tenantId, tab: 1),
    server: server,
    size: size,
    textScale: textScale,
  );
  api.script['GET /properties/$_leaseProperty'] = [
    apiFixture('agency/properties/property_roy'),
  ];
  arrange?.call(api);
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
  unawaited(
    navigator.pushNamed<Object?>(
      RouteName.agencyTenantOpeningBalance,
      arguments: const OpeningBalanceArgs(
        partyId: tenantId,
        leaseId: tenantLeaseId,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (app, api);
}

void main() {
  testWidgets('contenu initial : bail, montants, origine et note', (
    tester,
  ) async {
    await _open(tester);
    expect(find.text('Solde d’ouverture'), findsWidgets);
    expect(find.text('Bail concerné'), findsOneWidget);
    expect(find.text('Montants'), findsOneWidget);
    expect(find.text('Origine'), findsOneWidget);
    expect(find.textContaining('Date de migration'), findsOneWidget);
    expect(find.text('Ex. 4 500,00'), findsOneWidget);
    expect(find.text('Reste dû repris au bail'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Enregistrer le solde'), findsOneWidget);
    expect(
      find.text('Un solde d’ouverture existe déjà pour ce bail.'),
      findsNothing,
    );
  });

  testWidgets('total vide : message exact, rien n’est envoyé', (tester) async {
    final (app, _) = await _open(tester);
    await tapLabel(tester, 'Enregistrer le solde');
    expect(find.text('Champ requis.'), findsOneWidget);
    expect(find.text('Corrigez les champs signalés en rouge.'), findsOneWidget);
    expect(writesOf(app), isEmpty);
  });

  testWidgets('total nul puis payé supérieur au total : messages exacts', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.enterText(_field('Ex. 4 500,00'), '0');
    await tapLabel(tester, 'Enregistrer le solde');
    expect(
      find.text('Saisissez un montant supérieur à 0 (ex. 4 500,00).'),
      findsOneWidget,
    );
    await tapLabel(tester, 'Ajouter des détails · 3 champs facultatifs');
    await tester.enterText(_field('Ex. 4 500,00'), '100');
    await tester.enterText(_field('Ex. 2 000,00'), '250');
    await tapLabel(tester, 'Enregistrer le solde');
    expect(find.text('Le montant payé dépasse le total dû.'), findsOneWidget);
    expect(writesOf(app), isEmpty);
  });

  testWidgets('reste dû recalculé à la saisie', (tester) async {
    await _open(tester);
    await tapLabel(tester, 'Ajouter des détails · 3 champs facultatifs');
    await tester.enterText(_field('Ex. 4 500,00'), '4500');
    await tester.enterText(_field('Ex. 2 000,00'), '2000');
    await tester.pumpAndSettle();
    expect(find.textContaining('2\u202f500,00'), findsOneWidget);
  });

  testWidgets('date de migration choisie aux roulettes puis envoyée', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.enterText(_field('Ex. 4 500,00'), '4500');
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is KitPickField && w.semanticLabel == 'Date de migration',
      ),
    );
    await tester.pumpAndSettle();
    await pickOnWheel(tester, DateTime(2025, 3, 5));
    await tapLabel(tester, 'Enregistrer le solde');
    final body = writesOf(app).single.body! as Map<String, Object?>;
    expect(body['migrated_on'], '2025-03-05');
  });

  testWidgets('enregistrement : corps envoyé, encart et retour à la fiche', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.enterText(_field('Ex. 4 500,00'), '4500,00');
    await tapLabel(tester, 'Enregistrer le solde');
    final post = writesOf(app).single;
    expect(
      post.path,
      '/org/$agencyOrgId/rent/leases/$tenantLeaseId/opening-balance',
    );
    final body = post.body! as Map<String, Object?>;
    expect(body['total_minor'], 450000);
    expect(body['paid_minor'], 0);
    expect(body['migrated_on'], isA<String>());
    expect(body['client_id'], isNotEmpty);
    expect(find.text('Solde d’ouverture enregistré'), findsOneWidget);
    expect(
      find.text('Un solde d’ouverture existe déjà pour ce bail.'),
      findsOneWidget,
    );
    expect(find.text('Retour à la fiche du locataire'), findsOneWidget);
    expect(find.text('Voir la quittance de reprise'), findsOneWidget);
    expect(find.text('Enregistrer le solde'), findsNothing);
  });

  testWidgets('solde déjà existant côté serveur : encart, pas d’erreur', (
    tester,
  ) async {
    await _open(
      tester,
      arrange: (server) =>
          server.script['POST /rent/leases/$tenantLeaseId/opening-balance'] = [
            apiProblem(
              'agency/tenant_tools/problem_opening_exists',
              status: 409,
            ),
          ],
    );
    await tester.enterText(_field('Ex. 4 500,00'), '4500');
    await tapLabel(tester, 'Enregistrer le solde');
    expect(
      find.text('Un solde d’ouverture existe déjà pour ce bail.'),
      findsOneWidget,
    );
  });

  testWidgets('route absente du serveur : message d’indisponibilité', (
    tester,
  ) async {
    await _open(
      tester,
      arrange: (server) =>
          server.script['POST /rent/leases/$tenantLeaseId/opening-balance'] = [
            apiProblem(
              'agency/tenant_tools/problem_route_missing',
              status: 404,
            ),
          ],
    );
    await tester.enterText(_field('Ex. 4 500,00'), '4500');
    await tapLabel(tester, 'Enregistrer le solde');
    expect(
      find.textContaining('cette fonction n’est pas disponible sur le serveur'),
      findsOneWidget,
    );
    expect(find.text('Solde d’ouverture enregistré'), findsNothing);
  });

  testWidgets('bail introuvable : message et reprise', (tester) async {
    await _open(
      tester,
      arrange: (server) => server.script['GET /leases/$tenantLeaseId'] = [
        apiProblem('agency/problem_role_forbidden', status: 403),
      ],
    );
    expect(find.text('Réessayer'), findsOneWidget);
    await tapLabel(tester, 'Réessayer');
    expect(find.text('Enregistrer le solde'), findsOneWidget);
  });

  testWidgets('accessible depuis l’onglet Baux de la fiche', (tester) async {
    await openTools(
      tester,
      path: RouteName.agencyTenant,
      arguments: const ResourceArgs(tenantId, tab: 1),
    );
    await tapLabel(tester, 'Initialiser le solde d’ouverture');
    expect(topRoute(tester), RouteName.agencyTenantOpeningBalance);
  });

  for (final (width, scale) in [(320.0, 1.0), (375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à ${width.toInt()} px, texte x$scale', (
      tester,
    ) async {
      await _open(tester, size: Size(width, 700), textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}
