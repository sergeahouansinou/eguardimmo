import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/maintenance/maintenance_route_names.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'maintenance_board_api.dart';

Future<(Harness, MaintenanceBoardApi)> _open(
  WidgetTester tester, {
  String id = scheduledId,
  MaintenanceBoardApi? server,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => openMaintenance(
  tester,
  MaintenanceRoutes.journalDetail,
  arguments: args(id),
  server: server,
  size: size,
  textScale: textScale,
);

MaintenanceBoardApi _with(String id, String fixture) =>
    MaintenanceBoardApi()..details['/interventions/$id'] = fixture;

Future<void> _confirm(WidgetTester tester, String action) async {
  await tapAt(tester, find.text(action));
  await tapAt(tester, find.text('Oui, continuer'));
}

String _last(RecordedCall call) => call.path.split('/').last;

void main() {
  testWidgets('planifiée : fiche complète et dock démarrer / annuler', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Détail intervention',
      'INT-2026-0001',
      'Entretien annuel de la chaudière',
      'Informations',
      'Équipement',
      'Chaudière Saunier Duval',
      'Prestataire, visite et devis',
      'Ramonage du Port SARL',
      'Checklist (0/3)',
      'Contrôler la combustion',
      'Historique',
      'Démarrer l’intervention',
      'Annuler l’intervention',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
  });

  testWidgets('démarrer : confirmation puis POST avec la version lue', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Démarrer l’intervention'));
    expect(find.text('Démarrer cette intervention ?'), findsOneWidget);
    expect(find.text('Annuler'), findsWidgets);
    app.api.calls.clear();
    await tapAt(tester, find.text('Oui, continuer'));
    final post = writes(app).single;
    expect(post.path, endsWith('/interventions/$scheduledId/start'));
    expect(post.body, containsPair('lock_version', 5));
    expect(post.headers?['Idempotency-Key'], hasLength(greaterThan(7)));
    expect(find.text('Statut mis à jour'), findsOneWidget);
  });

  testWidgets('refus de la confirmation : aucune écriture', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Annuler l’intervention'));
    expect(find.text('Annuler cette intervention ?'), findsOneWidget);
    await tapAt(tester, find.text('Annuler').last);
    expect(writes(app), isEmpty);
  });

  testWidgets('annuler : POST cancel', (tester) async {
    final (app, _) = await _open(tester);
    await _confirm(tester, 'Annuler l’intervention');
    expect(_last(writes(app).single), 'cancel');
    expect(find.text('Statut mis à jour'), findsOneWidget);
  });

  testWidgets('en cours : terminer envoie la date du jour et une note', (
    tester,
  ) async {
    final (app, _) = await _open(tester, id: inProgressId);
    await _confirm(tester, 'Marquer comme terminée');
    final post = writes(app).single;
    expect(_last(post), 'complete');
    expect(
      post.body,
      allOf(
        containsPair('completed_on', '2026-11-25'),
        containsPair('note', 'Travaux terminés.'),
        containsPair('lock_version', 6),
      ),
    );
  });

  testWidgets('terminée : clôturer sans facture motive la clôture', (
    tester,
  ) async {
    final server = _with(scheduledId, 'intervention_completed');
    final (app, _) = await _open(tester, server: server);
    expect(find.text('Rouvrir l’intervention'), findsOneWidget);
    await _confirm(tester, 'Clôturer l’intervention');
    final post = writes(app).single;
    expect(_last(post), 'close');
    expect(
      post.body,
      containsPair('no_invoice_reason', 'Clôturée sans facture.'),
    );
  });

  testWidgets('terminée : rouvrir', (tester) async {
    final server = _with(scheduledId, 'intervention_completed');
    final (app, _) = await _open(tester, server: server);
    await _confirm(tester, 'Rouvrir l’intervention');
    expect(_last(writes(app).single), 'reopen');
  });

  testWidgets('clôturée : bandeau, aucun dock', (tester) async {
    final server = _with(scheduledId, 'intervention_closed');
    await _open(tester, server: server);
    expect(find.text('Intervention clôturée'), findsWidgets);
    expect(find.text('Clôturer l’intervention'), findsNothing);
    expect(find.text('Démarrer l’intervention'), findsNothing);
  });

  testWidgets('annulée : bandeau, checklist absente', (tester) async {
    final server = _with(scheduledId, 'intervention_cancelled');
    await _open(tester, server: server);
    expect(find.text('Intervention annulée'), findsWidgets);
    expect(find.textContaining('Checklist'), findsNothing);
  });

  testWidgets('cocher un point de checklist : PATCH puis rechargement', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    app.api.calls.clear();
    await tapAt(tester, find.text('Contrôler la combustion'));
    final patch = app.api.calls.singleWhere((c) => c.method == 'PATCH');
    expect(
      patch.path,
      endsWith('/interventions/$scheduledId/checklist/$checklistItemId'),
    );
    expect(patch.body, {'done': true});
    expect(
      app.api.calls.where(
        (c) => c.path.endsWith('/interventions/$scheduledId'),
      ),
      isNotEmpty,
    );
  });

  testWidgets('rôle sans droit de gestion : lecture seule', (tester) async {
    final server = MaintenanceBoardApi()..roles = 'agency/roles_accountant';
    final (app, _) = await _open(tester, server: server);
    expect(find.text('Démarrer l’intervention'), findsNothing);
    app.api.calls.clear();
    await tapAt(tester, find.text('Contrôler la combustion'));
    expect(writes(app), isEmpty);
  });

  testWidgets('écriture refusée : message du serveur, fiche conservée', (
    tester,
  ) async {
    final server = MaintenanceBoardApi()
      ..script['POST /interventions/$scheduledId/start'] = [
        apiProblem(
          'agency/maintenance/problem_equipment_transition',
          status: 409,
        ),
      ];
    await _open(tester, server: server);
    await _confirm(tester, 'Démarrer l’intervention');
    expect(
      find.text('Changement d\'état de l\'équipement interdit.'),
      findsOneWidget,
    );
    expect(find.text('Statut mis à jour'), findsNothing);
    expect(find.text('INT-2026-0001'), findsWidgets);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = MaintenanceBoardApi()
      ..script['GET /interventions/$scheduledId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('INT-2026-0001'), findsWidgets);
  });

  testWidgets('toucher l’équipement ouvre sa fiche', (tester) async {
    final (app, _) = await _open(tester);
    await tapAt(tester, find.text('Chaudière Saunier Duval'));
    expect(app.router.current.name, contains('equipements'));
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

  test('la route du journal est sous la maintenance', () {
    expect(
      MaintenanceRoutes.journalDetail,
      startsWith(RouteName.agencyMaintenanceHome),
    );
  });
}
