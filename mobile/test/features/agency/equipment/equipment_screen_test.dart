import 'package:eguardimmo/features/agency/equipment/equipment_route_names.dart';
import 'package:eguardimmo/features/agency/maintenance/maintenance_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../maintenance/maintenance_board_api.dart';

Future<(Harness, MaintenanceBoardApi)> _open(
  WidgetTester tester, {
  String id = equipmentId,
  MaintenanceBoardApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openMaintenance(
  tester,
  EquipmentRoutes.detail,
  arguments: args(id),
  server: server,
  size: size,
  textScale: textScale,
);

void main() {
  testWidgets('fiche complète : informations, lieu, notes et interventions', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Détail équipement',
      'EQP-0001',
      'Chaudière Saunier Duval',
      'Informations',
      'Saunier Duval',
      'ThemaPlus Condens F30',
      'SD-30-48215',
      'Localisation',
      'Résidence Bigot',
      'Notes',
      'Chaudière au gaz dans le cellier. Clé du local chez le gardien.',
      'Interventions liées',
      'Panne de chaudière',
      'Entretien annuel de la chaudière',
      'Marquer « À maintenir »',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
  });

  testWidgets('sans notes ni intervention : sections vides propres', (
    tester,
  ) async {
    await _open(tester, id: outOfServiceId);
    expect(find.text('Notes'), findsNothing);
    expect(find.text('Aucune intervention liée'), findsOneWidget);
    expect(find.text('Remettre en service'), findsOneWidget);
  });

  testWidgets('changer l’état : confirmation, POST avec la version lue', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Marquer « À maintenir »'));
    expect(
      find.text('Marquer cet équipement comme nécessitant une maintenance ?'),
      findsOneWidget,
    );
    app.api.calls.clear();
    await tapAt(tester, find.text('Oui, continuer'));
    final post = writes(app).single;
    expect(post.path, endsWith('/equipment/$equipmentId/status'));
    expect(
      post.body,
      allOf(
        containsPair('status', 'needs_maintenance'),
        containsPair('lock_version', 1),
      ),
    );
    expect(find.text('Statut mis à jour'), findsOneWidget);
  });

  testWidgets('refus de la confirmation : aucune écriture', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Marquer « À maintenir »'));
    await tapAt(tester, find.text('Annuler').last);
    expect(writes(app), isEmpty);
  });

  testWidgets('transition refusée : message du serveur', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['POST /equipment/$equipmentId/status'] = [
        apiProblem(
          'agency/maintenance/problem_equipment_transition',
          status: 409,
        ),
      ];
    await _open(tester, server: server);
    await tapAt(tester, find.text('Marquer « À maintenir »'));
    await tapAt(tester, find.text('Oui, continuer'));
    expect(
      find.text("Changement d'état de l'équipement interdit."),
      findsOneWidget,
    );
    expect(find.text('Statut mis à jour'), findsNothing);
  });

  testWidgets('rôle sans droit de gestion : aucun dock', (tester) async {
    final server = MaintenanceBoardApi()..roles = 'agency/roles_accountant';
    await _open(tester, server: server);
    expect(find.text('Marquer « À maintenir »'), findsNothing);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['GET /equipment/$equipmentId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('EQP-0001'), findsWidgets);
  });

  testWidgets('toucher une intervention ouvre sa fiche', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Panne de chaudière'));
    expect(app.router.current.name, MaintenanceRoutes.journalDetail);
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
