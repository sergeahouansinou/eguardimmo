import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/shared/planche/planche.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import '../../../helpers/wheel.dart';
import 'requests_harness.dart';

Future<(Harness, RequestsApi)> _open(
  WidgetTester tester, {
  String id = reportedId,
  RequestsApi? server,
  Size size = const Size(390, 2600),
  double textScale = 1,
}) => openRequests(
  tester,
  detailRoute,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

RecordedCall _post(Harness app, String suffix) =>
    callsOf(app, 'POST').singleWhere((call) => call.path.endsWith(suffix));

Future<void> _tapField(WidgetTester tester, String hint, String text) async {
  final field = find.widgetWithText(TextField, hint);
  await tester.ensureVisible(field.first);
  await tester.enterText(field.first, text);
  await tester.pumpAndSettle();
}

Future<void> _pickChoice(
  WidgetTester tester,
  String label,
  String option,
) async {
  final field = find.byWidgetPredicate(
    (w) => w is PlancheSelectField && w.semanticLabel == label,
  );
  await tester.ensureVisible(field);
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> _pickDay(WidgetTester tester, String label, DateTime day) async {
  await tester.tap(
    find.byWidgetPredicate(
      (w) => w is PlancheSelectField && w.semanticLabel == label,
    ),
  );
  await tester.pumpAndSettle();
  await pickOnWheel(tester, day);
}

void main() {
  testWidgets('fiche signalée : résumé, informations, commentaires, dock', (
    tester,
  ) async {
    await _open(tester);
    for (final text in [
      'Détail demande',
      'Fuite sous l\'évier',
      'INT-2026-0001',
      'Signalée',
      'Plomberie',
      'Normale',
      'De l\'eau coule sous l\'évier de la cuisine.',
      'Informations',
      'Lot',
      'LOT-61222 · Marseille',
      'Pièce',
      'Cuisine',
      'Origine',
      'Signalée par le locataire',
      'Signalée le',
      'Urgence signalée',
      'Rapidement',
      'Disponibilités',
      'Soirs après 18 h',
      'Locataire',
      'Caroline Guillaume',
      'Affectation',
      'Prestataire',
      'Non assigné',
      'Commentaires (2)',
      'Équipe',
      'Visible locataire',
      'Interne',
      'Le plombier passe mardi matin.',
      'Voir avec le propriétaire avant tout devis.',
      'Visible par le locataire',
      'Classer sans suite',
      'Qualifier la demande',
      'Annuler la demande',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(find.byTooltip('Envoyer le commentaire'), findsOneWidget);
  });

  testWidgets(
    'fiche qualifiée : responsabilité, échéance, ouvrir l\'intervention',
    (tester) async {
      final (app, _) = await _open(tester, id: qualifiedId);
      for (final text in [
        'Qualifiée',
        'Responsabilité',
        'Propriétaire',
        'Échéance',
        'Ouvrir l’intervention',
        'Annuler la demande',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(find.text('Qualifier la demande'), findsNothing);
      await tapText(tester, 'Ouvrir l’intervention');
      expect(app.router.current.name, RouteName.agencyIntervention);
    },
  );

  testWidgets('fiche classée sans suite : motif, aucune action', (
    tester,
  ) async {
    await _open(tester, id: declinedId);
    expect(find.text('Demande classée sans suite'), findsOneWidget);
    expect(find.text('Aucun désordre constaté sur place.'), findsOneWidget);
    expect(find.text('Qualifier la demande'), findsNothing);
    expect(find.text('Annuler la demande'), findsNothing);
  });

  testWidgets('fiche annulée', (tester) async {
    await _open(tester, id: cancelledId);
    expect(find.text('Demande annulée'), findsOneWidget);
    expect(find.text('Annuler la demande'), findsNothing);
  });

  testWidgets('téléphone et e-mail du locataire quand ils existent', (
    tester,
  ) async {
    final detail = reqObject('detail_reported');
    final tenants =
        (detail['data']! as Map<String, Object?>)['tenants']! as List<Object?>;
    (tenants.first! as Map<String, Object?>)
      ..['phone'] = '+33 6 12 34 56 78'
      ..['email'] = 'caroline@example.test';
    final server = RequestsApi()
      ..script['GET /interventions/$reportedId'] = [detail];
    await _open(tester, server: server);
    expect(find.text('+33 6 12 34 56 78'), findsOneWidget);
    expect(find.text('caroline@example.test'), findsOneWidget);
  });

  testWidgets('lecture en échec : message puis Réessayer', (tester) async {
    final server = RequestsApi()
      ..script['GET /interventions/$reportedId'] = [networkFailure()];
    await _open(tester, server: server);
    expect(find.text('Chargement impossible'), findsOneWidget);
    await tapText(tester, 'Réessayer');
    expect(find.text('Fuite sous l\'évier'), findsOneWidget);
  });

  testWidgets('qualifier : champs requis puis POST avec lock_version', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Qualifier la demande');
    expect(find.text('Qualifier la demande'), findsWidgets);
    await tester.tap(find.text('Qualifier').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Choisissez une priorité et une responsabilité.'),
      findsOneWidget,
    );
    expect(callsOf(app, 'POST'), isEmpty);

    await tester.tap(find.text('Urgente').last);
    await _pickChoice(tester, 'Responsabilité', 'Partagée');
    await _pickDay(tester, 'Échéance', DateTime(2027, 1, 5));
    await tester.tap(find.text('Qualifier').last);
    await tester.pump();
    await tester.pumpAndSettle();

    final call = _post(app, '/qualify');
    expect(call.path, endsWith('/interventions/$reportedId/qualify'));
    expect(call.body, {
      'lock_version': 1,
      'priority': 'urgent',
      'responsibility': 'shared',
      'due_on': '2027-01-05',
    });
    expect(call.headers, contains('Idempotency-Key'));
  });

  testWidgets('classer sans suite : motif et explication, POST decline', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Classer sans suite');
    await tester.tap(find.text('Classer').last);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Le motif et l’explication (3 caractères minimum) sont requis.',
      ),
      findsOneWidget,
    );
    expect(callsOf(app, 'POST'), isEmpty);

    await _pickChoice(tester, 'Motif', 'Doublon');
    await _tapField(
      tester,
      'Expliquez la décision au locataire',
      'Déjà traitée',
    );
    await tester.tap(find.text('Classer').last);
    await tester.pumpAndSettle();

    final call = _post(app, '/decline');
    expect(call.body, {
      'lock_version': 1,
      'reason': 'duplicate',
      'note': 'Déjà traitée',
    });
    expect(call.headers, contains('Idempotency-Key'));
  });

  testWidgets('annuler : confirmation puis POST cancel', (tester) async {
    final (app, _) = await _open(tester);
    await tapText(tester, 'Annuler la demande');
    expect(find.text('Annuler cette demande ?'), findsOneWidget);
    await tester.tap(find.text('Retour'));
    await tester.pumpAndSettle();
    expect(callsOf(app, 'POST'), isEmpty);

    await tapText(tester, 'Annuler la demande');
    await tester.tap(find.text('Oui, continuer'));
    await tester.pump();
    await tester.pumpAndSettle();
    final call = _post(app, '/cancel');
    expect(call.body, {'lock_version': 1});
    expect(call.headers, contains('Idempotency-Key'));
  });

  testWidgets('commentaire : saisie requise puis POST visible locataire', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await tester.ensureVisible(find.byTooltip('Envoyer le commentaire'));
    await tester.tap(find.byTooltip('Envoyer le commentaire'));
    await tester.pumpAndSettle();
    expect(find.text('Saisissez un commentaire.'), findsOneWidget);
    expect(callsOf(app, 'POST'), isEmpty);

    await tester.enterText(
      find.widgetWithText(TextField, 'Ajouter un commentaire…'),
      'Locataire prévenu',
    );
    await tester.tap(find.byType(PlancheSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Envoyer le commentaire'));
    await tester.pump();
    await tester.pumpAndSettle();
    final call = _post(app, '/comments');
    expect(call.body, {
      'text': 'Locataire prévenu',
      'visible_to_tenant': true,
      'visible_to_owner': false,
    });
    expect(call.headers, contains('Idempotency-Key'));
  });

  testWidgets('conflit de version : message puis rechargement', (tester) async {
    final server = RequestsApi()
      ..script['POST /interventions/$reportedId/cancel'] = [
        apiProblem(
          'agency/service_requests/problem_stale_version',
          status: 409,
        ),
      ];
    final (app, _) = await _open(tester, server: server);
    await tapText(tester, 'Annuler la demande');
    await tester.tap(find.text('Oui, continuer'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      app.api.calls
          .where(
            (call) =>
                call.method == 'GET' &&
                call.path.endsWith('/interventions/$reportedId'),
          )
          .length,
      2,
    );
  });

  testWidgets('comptable : aucune action ni saisie de commentaire', (
    tester,
  ) async {
    final server = RequestsApi()..roles = 'agency/roles_accountant';
    await _open(tester, server: server);
    expect(find.text('Fuite sous l\'évier'), findsOneWidget);
    expect(find.text('Qualifier la demande'), findsNothing);
    expect(find.text('Annuler la demande'), findsNothing);
    expect(find.byTooltip('Envoyer le commentaire'), findsNothing);
    expect(find.text('Le plombier passe mardi matin.'), findsOneWidget);
  });

  for (final (size, scale) in [
    (const Size(375, 2600), 1.0),
    (const Size(320, 2600), 1.0),
    (const Size(320, 3600), 2.0),
  ]) {
    testWidgets('aucun débordement à ${size.width.toInt()} px ×$scale', (
      tester,
    ) async {
      await _open(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      await tapText(tester, 'Qualifier la demande');
      expect(tester.takeException(), isNull);
    });
  }
}
