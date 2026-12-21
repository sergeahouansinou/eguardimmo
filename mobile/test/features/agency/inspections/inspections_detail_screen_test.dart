import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/widgets/app_sheet.dart';
import 'package:eguardimmo/core/widgets/inline_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'inspections_api.dart';
import 'inspections_harness.dart';

Future<(Harness, InspectionsApi)> _open(
  WidgetTester tester,
  String id, {
  InspectionsApi? server,
  int tab = 0,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) => openInspections(
  tester,
  server: server,
  route: RouteName.agencyInspection,
  arguments: detailArgs(id, tab: tab),
  size: size,
  textScale: textScale,
);

List<RecordedCall> _posts(Harness app) =>
    app.api.calls.where((c) => c.method == 'POST').toList();

void main() {
  group('fiche d’une entrée publiée', () {
    testWidgets('affiche le contexte, les signataires et fige l’état', (
      tester,
    ) async {
      await _open(tester, entryId);
      expect(find.text('État des lieux d’entrée'), findsOneWidget);
      expect(find.text('Résidence Chevalier · LOT-74737'), findsOneWidget);
      expect(find.text('BL-2026-87122'), findsOneWidget);
      expect(
        find.text('Agent Immo · Mandataire · le 10 nov. 2026'),
        findsOneWidget,
      );
      expect(
        find.textContaining('cet état des lieux est figé'),
        findsOneWidget,
      );
      expect(find.text('Modifier'), findsNothing);
      expect(find.text('Publier au locataire'), findsNothing);
    });

    testWidgets('ouvre le PDF et le partage', (tester) async {
      final (app, _) = await _open(tester, entryId);
      await tapText(tester, 'Partager le PDF');
      expect(app.sharer.shared, hasLength(1));
      expect(app.sharer.shared.single.mimeType, 'application/pdf');
      expect(app.sharer.shared.single.bytes, pdfBytes);
      expect(
        app.api.calls.where((c) => c.method == 'DOWNLOAD').single.path,
        '/org/${agencyIdOf(app)}/inspections/$entryId/document',
      );
    });

    testWidgets('l’onglet Remarques liste la remarque à traiter', (
      tester,
    ) async {
      await _open(tester, entryId);
      await tapText(tester, 'Remarques (1)');
      expect(find.text('À traiter'), findsOneWidget);
      expect(find.text('Une tache au plafond du salon.'), findsOneWidget);
      expect(find.text('Complément à l’entrée'), findsOneWidget);
    });

    testWidgets('répondre : saisie, confirmation, envoi puis relecture', (
      tester,
    ) async {
      final (app, _) = await _open(tester, entryId, tab: 1);
      await tapText(tester, 'Répondre');
      await tapText(tester, 'Accepter');
      await tester.enterText(
        find.descendant(
          of: find.byType(AppSheet),
          matching: find.byType(TextFormField),
        ),
        'Ajoutée au dossier.',
      );
      await tapText(tester, 'Continuer');
      expect(find.text('Envoyer cette réponse ?'), findsOneWidget);
      expect(_posts(app), isEmpty);
      await tapText(tester, 'Envoyer la réponse');
      final post = _posts(app).single;
      expect(post.path, endsWith('/inspection-remarks/$remarkId/answer'));
      expect(post.body, {'answer': 'accepted', 'body': 'Ajoutée au dossier.'});
      expect(find.text('Acceptée'), findsOneWidget);
      expect(find.text('Répondre'), findsNothing);
    });

    testWidgets('annuler la confirmation n’envoie rien', (tester) async {
      final (app, _) = await _open(tester, entryId, tab: 1);
      await tapText(tester, 'Répondre');
      await tester.enterText(
        find.descendant(
          of: find.byType(AppSheet),
          matching: find.byType(TextFormField),
        ),
        'Bien noté.',
      );
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Revenir');
      expect(_posts(app), isEmpty);
      expect(find.text('Répondre'), findsOneWidget);
    });

    testWidgets('une remarque déjà traitée (409) est relue sans doublon', (
      tester,
    ) async {
      final server = InspectionsApi();
      final (app, _) = await _open(tester, entryId, server: server, tab: 1);
      server.script['POST /inspection-remarks/$remarkId/answer'] = [
        apiProblem(
          'agency/inspections/problem_inspection_remark_answered',
          status: 409,
        ),
      ];
      server.remarks = apiFixture('agency/inspections/remarks_answered');
      await tapText(tester, 'Répondre');
      await tester.enterText(
        find.descendant(
          of: find.byType(AppSheet),
          matching: find.byType(TextFormField),
        ),
        'Ajoutée au dossier.',
      );
      await tapText(tester, 'Continuer');
      await tapText(tester, 'Envoyer la réponse');
      expect(_posts(app), hasLength(1));
      expect(find.textContaining('déjà reçu une réponse'), findsWidgets);
      expect(find.text('Répondre'), findsNothing);
    });
  });

  group('fiche d’une sortie en brouillon', () {
    testWidgets('propose Modifier et Publier', (tester) async {
      await _open(tester, exitId);
      expect(find.text('Brouillon'), findsWidgets);
      expect(find.text('Modifier'), findsOneWidget);
      expect(find.text('Publier au locataire'), findsOneWidget);
      expect(find.text('Aucun signataire déclaré.'), findsOneWidget);
    });

    testWidgets('publier demande confirmation puis relit la fiche', (
      tester,
    ) async {
      final (app, server) = await _open(tester, exitId);
      await tapText(tester, 'Publier au locataire');
      expect(find.text('Publier cet état des lieux ?'), findsOneWidget);
      expect(_posts(app), isEmpty);
      await tester.tap(find.text('Publier au locataire').last);
      await tester.pumpAndSettle();
      expect(_posts(app).single.path, endsWith('/inspections/$exitId/publish'));
      expect(server.exitPublished, isTrue);
      expect(find.text('Publié'), findsWidgets);
      expect(find.text('Modifier'), findsNothing);
    });

    testWidgets('revenir sur la confirmation n’envoie rien', (tester) async {
      final (app, _) = await _open(tester, exitId);
      await tapText(tester, 'Publier au locataire');
      await tapText(tester, 'Revenir');
      expect(_posts(app), isEmpty);
      expect(find.text('Publier au locataire'), findsOneWidget);
    });

    testWidgets('un refus 409 de publication est expliqué', (tester) async {
      final server = InspectionsApi();
      final (app, _) = await _open(tester, exitId, server: server);
      server.script['POST /inspections/$exitId/publish'] = [
        apiProblem(
          'agency/inspections/problem_inspection_not_publishable',
          status: 409,
        ),
      ];
      await tapText(tester, 'Publier au locataire');
      await tester.tap(find.text('Publier au locataire').last);
      await tester.pumpAndSettle();
      expect(_posts(app), hasLength(1));
      expect(
        find.textContaining("est conforme à celui d'entrée"),
        findsWidgets,
      );
      expect(find.text('Publier au locataire'), findsOneWidget);
    });

    testWidgets('modifier envoie lock_version et les champs corrigés', (
      tester,
    ) async {
      final (app, _) = await _open(tester, exitId);
      await tapText(tester, 'Modifier');
      await tapText(tester, 'Conforme');
      await tapText(tester, 'Enregistrer');
      final patch = app.api.calls.singleWhere((c) => c.method == 'PATCH');
      expect(patch.path, endsWith('/inspections/$exitId'));
      final body = patch.body! as Map<String, Object?>;
      expect(body['lock_version'], 1);
      expect(body['exit_matches_entry'], true);
      expect(body['performed_by'], 'agent');
      expect(body.containsKey('kind'), isFalse);
      expect(body.containsKey('lease_id'), isFalse);
    });

    testWidgets('un 422 de modification est affiché sur la fiche', (
      tester,
    ) async {
      final server = InspectionsApi();
      final (app, _) = await _open(tester, exitId, server: server);
      server.script['PATCH /inspections/$exitId'] = [
        apiProblem('agency/inspections/problem_validation_failed', status: 422),
      ];
      await tapText(tester, 'Modifier');
      await tapText(tester, 'Enregistrer');
      expect(app.api.calls.where((c) => c.method == 'PATCH'), hasLength(1));
      expect(find.byType(InlineMessage), findsOneWidget);
      expect(find.text('Modifier'), findsOneWidget);
    });

    testWidgets('l’onglet Comparaison met en évidence les dégradations', (
      tester,
    ) async {
      await _open(tester, exitId);
      await tapText(tester, 'Comparaison');
      expect(find.text('Dégradations constatées'), findsOneWidget);
      expect(find.text('PDF d’entrée'), findsOneWidget);
      expect(find.text('PDF de sortie'), findsOneWidget);
      expect(find.text('Agent Immo, Locataire Test'), findsOneWidget);
      expect(find.textContaining('le serveur ne conserve pas'), findsOneWidget);
    });

    testWidgets('sans état d’entrée, la comparaison l’indique', (tester) async {
      final server = InspectionsApi();
      final rows = Map<String, Object?>.from(server.rows! as Map);
      rows['data'] = [
        for (final row in rows['data']! as List<Object?>)
          if ((row! as Map<String, Object?>)['kind'] == 'exit') row,
      ];
      server.rows = rows;
      await _open(tester, exitId, server: server);
      await tapText(tester, 'Comparaison');
      expect(
        find.textContaining('Aucun état des lieux d’entrée'),
        findsOneWidget,
      );
    });
  });

  testWidgets('une fiche introuvable (404) affiche l’erreur', (tester) async {
    final server = InspectionsApi()
      ..script['GET /inspections/$exitId'] = [
        problem(
          404,
          'inspection_not_found',
          'Cet état des lieux n\'existe pas ou ne vous est pas accessible.',
        ),
      ];
    await _open(tester, exitId, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.text('Publier au locataire'), findsNothing);
  });

  testWidgets('une fiche à 320 px et texte agrandi ne déborde pas', (
    tester,
  ) async {
    await _open(tester, entryId, size: const Size(320, 3000), textScale: 1.6);
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Remarques (1)');
    expect(tester.takeException(), isNull);
    await tapText(tester, 'Comparaison');
    expect(tester.takeException(), isNull);
  });
}

String agencyIdOf(Harness app) => app.api.calls
    .firstWhere((c) => c.path.startsWith('/org/'))
    .path
    .split('/')[2];
