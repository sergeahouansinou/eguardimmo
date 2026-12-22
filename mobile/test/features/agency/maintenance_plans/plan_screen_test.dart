import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/equipment/equipment_route_names.dart';
import 'package:eguardimmo/features/agency/maintenance_plans/maintenance_plans_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../maintenance/maintenance_board_api.dart';

Future<(Harness, MaintenanceBoardApi)> _open(
  WidgetTester tester, {
  String id = planId,
  MaintenanceBoardApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openMaintenance(
  tester,
  MaintenancePlanRoutes.detail,
  arguments: args(id),
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('plan actif : fiche complète et dock désactiver / supprimer', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Détail plan',
      'PLN-0001',
      'Entretien annuel de la chaudière',
      'Informations',
      'Équipement',
      'Chaudière Saunier Duval',
      'Planification',
      'Checklist (2/3)',
      'Contrôler la combustion',
      'Désactiver le plan',
      'Supprimer le plan',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
  });

  testWidgets('désactiver : confirmation, POST, toast', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Désactiver le plan'));
    expect(find.text('Désactiver ce plan de maintenance ?'), findsOneWidget);
    app.api.calls.clear();
    await tapAt(tester, find.text('Oui, continuer'));
    final post = writes(app).single;
    expect(post.method, 'POST');
    expect(post.path, endsWith('/maintenance-plans/$planId/deactivate'));
    expect(find.text('Plan désactivé'), findsOneWidget);
  });

  testWidgets('plan inactif : activer', (tester) async {
    final (app, _) = await _open(tester, id: inactivePlanId);
    expect(find.text('Activer le plan'), findsOneWidget);
    await tapAt(tester, find.text('Activer le plan'));
    await tapAt(tester, find.text('Oui, continuer'));
    expect(
      writes(app).single.path,
      endsWith('/maintenance-plans/$inactivePlanId/activate'),
    );
    expect(find.text('Plan activé'), findsOneWidget);
  });

  testWidgets('refus de la confirmation : aucune écriture', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Désactiver le plan'));
    await tapAt(tester, find.text('Annuler').last);
    expect(writes(app), isEmpty);
  });

  testWidgets('supprimer : DELETE puis écran « Plan supprimé »', (
    tester,
  ) async {
    final (app, _) = await openMaintenance(
      tester,
      RouteName.agencyMaintenanceHome,
    );
    await tapAt(tester, find.text('Plans'));
    await tapAt(tester, find.text('Entretien annuel de la chaudière'));
    expect(app.router.current.name, MaintenancePlanRoutes.detail);
    await tapAt(tester, find.text('Supprimer le plan'));
    expect(find.text('Supprimer définitivement ce plan ?'), findsOneWidget);
    await tapAt(tester, find.text('Oui, continuer'));
    final call = writes(app).single;
    expect(call.method, 'DELETE');
    expect(call.path, endsWith('/maintenance-plans/$planId'));
    expect(find.text('Plan supprimé'), findsWidgets);
    expect(find.text('Ce plan ne génère plus d’intervention.'), findsOneWidget);
    expect(find.text('Désactiver le plan'), findsNothing);
    await tapAt(tester, find.text('Retour à la maintenance'));
    expect(app.router.current.name, RouteName.agencyMaintenanceHome);
  });

  testWidgets('écriture refusée : message du serveur', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['POST /maintenance-plans/$planId/deactivate'] = [
        problem(409, 'plan_transition_invalid', 'Ce plan est déjà inactif.'),
      ];
    await _open(tester, server: server);
    await tapAt(tester, find.text('Désactiver le plan'));
    await tapAt(tester, find.text('Oui, continuer'));
    expect(find.text('Ce plan est déjà inactif.'), findsOneWidget);
    expect(find.text('Plan désactivé'), findsNothing);
  });

  testWidgets('rôle sans droit de gestion : aucun dock', (tester) async {
    final server = MaintenanceBoardApi()..roles = 'agency/roles_accountant';
    await _open(tester, server: server);
    expect(find.text('Désactiver le plan'), findsNothing);
    expect(find.text('Supprimer le plan'), findsNothing);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['GET /maintenance-plans/$planId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('PLN-0001'), findsWidgets);
  });

  testWidgets('toucher l’équipement ouvre sa fiche', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Chaudière Saunier Duval'));
    expect(app.router.current.name, EquipmentRoutes.detail);
  });

  for (final (size, scale) in [
    (const Size(375, 800), 1.0),
    (const Size(320, 800), 1.0),
    (const Size(320, 800), 2.0),
  ]) {
    testWidgets('sans débordement à ${size.width.toInt()} x$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
    });
  }
}
