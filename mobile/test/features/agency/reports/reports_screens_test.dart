import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import 'reports_harness.dart';

const _tall = Size(390, 2400);
const _narrow = Size(320, 2400);

Future<void> _tapText(
  WidgetTester tester,
  String text, {
  bool last = false,
}) async {
  final finder = last ? find.text(text).last : find.text(text);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('accueil Rapports', () {
    testWidgets('liste : mandant, statut et solde, ouverture de la fiche', (
      tester,
    ) async {
      final app = await pumpReports(tester);
      expect(find.text('William Gimenez'), findsWidgets);
      expect(find.text('Publié'), findsWidgets);
      expect(find.text('Généré'), findsWidgets);
      await tester.tap(find.text('William Gimenez').first);
      await tester.pumpAndSettle();
      final settings = app.navigated.last;
      expect(settings.name, RouteName.agencyReport);
      expect((settings.arguments! as ResourceArgs).id, isNotEmpty);
    });

    testWidgets('liste vide : message explicatif', (tester) async {
      final server = ReportsApi()
        ..list = {
          'data': <Object?>[],
          'links': <String, Object?>{},
          'meta': {'next_cursor': null},
        };
      await pumpReports(tester, server: server);
      expect(
        find.textContaining('Aucun compte rendu de gestion'),
        findsOneWidget,
      );
    });

    testWidgets(
      '403 sur la liste : erreur et nouvel essai, pas de liste vide',
      (tester) async {
        final server = ReportsApi()
          ..overrides['GET /reporting/management-reports'] = forbidden();
        await pumpReports(tester, server: server);
        expect(
          find.text('Vous n’avez pas accès à cette ressource.'),
          findsOneWidget,
        );
        expect(find.text('Réessayer'), findsOneWidget);
        expect(find.textContaining('Aucun compte rendu'), findsNothing);
      },
    );

    testWidgets('onglet À produire : tableau de la période', (tester) async {
      await pumpReports(tester);
      await tester.tap(find.text('À produire'));
      await tester.pumpAndSettle();
      expect(find.text('1 publié'), findsOneWidget);
      expect(find.text('CR-2027-0001'), findsWidgets);
    });

    testWidgets('liens vers l’analytique et les attestations', (tester) async {
      final app = await pumpReports(tester);
      await tester.tap(find.byTooltip('Attestations'));
      await tester.pumpAndSettle();
      expect(app.navigated.last.name, RouteName.agencyAttestations);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await pumpReports(tester, size: const Size(320, 640), textScale: 1.3);
      expect(tester.takeException(), isNull);
      await _tapText(tester, 'À produire');
      expect(tester.takeException(), isNull);
      await _tapText(tester, 'Registres');
      expect(tester.takeException(), isNull);
    });
  });

  group('fiche d’un compte rendu', () {
    testWidgets('généré : totaux, lignes et actions de publication', (
      tester,
    ) async {
      await pumpReports(tester, screen: Screen.report, size: _tall);
      expect(find.text('William Gimenez'), findsOneWidget);
      expect(find.text('Solde de clôture'), findsOneWidget);
      expect(find.textContaining('Loyers et charges appelés'), findsOneWidget);
      expect(find.text('Publier'), findsOneWidget);
      expect(find.text('Programmer la publication'), findsOneWidget);
      expect(find.text('Abandonner'), findsOneWidget);
    });

    testWidgets('publication : confirmation, écriture avec clé, état publié', (
      tester,
    ) async {
      final app = await pumpReports(tester, screen: Screen.report, size: _tall);
      await _tapText(tester, 'Publier');
      expect(find.text('Publier ce compte rendu ?'), findsOneWidget);
      expect(callsTo(app, 'POST', '/publish'), isEmpty);
      await _tapText(tester, 'Confirmer la publication');
      final post = callsTo(app, 'POST', '/publish').single;
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Compte rendu publié.'), findsOneWidget);
      expect(find.text('Rectifier'), findsOneWidget);
      expect(find.text('Publier'), findsNothing);
    });

    testWidgets('publication refusée : on reste sur l’état du serveur', (
      tester,
    ) async {
      final server = ReportsApi()
        ..overrides['POST /reporting/management-reports/$generatedId/publish'] =
            apiProblem('agency/reports/problem_stale_version', status: 409);
      await pumpReports(
        tester,
        screen: Screen.report,
        size: _tall,
        server: server,
      );
      await _tapText(tester, 'Publier');
      await _tapText(tester, 'Confirmer la publication');
      expect(
        find.textContaining('modifié depuis votre lecture'),
        findsOneWidget,
      );
      expect(find.text('Compte rendu publié.'), findsNothing);
    });

    testWidgets('brouillon : générer, sans publication ni aperçu', (
      tester,
    ) async {
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        id: draftId,
        size: _tall,
      );
      expect(find.text('Mandant (brouillon)'), findsOneWidget);
      expect(find.text('Publier'), findsNothing);
      expect(find.textContaining('PDF'), findsNothing);
      await _tapText(tester, 'Générer');
      await _tapText(tester, 'Générer', last: true);
      expect(callsTo(app, 'POST', '/generate'), hasLength(1));
    });

    testWidgets('abandon : confirmation avant l’écriture', (tester) async {
      final app = await pumpReports(tester, screen: Screen.report, size: _tall);
      await _tapText(tester, 'Abandonner');
      expect(find.text('Abandonner ce compte rendu ?'), findsOneWidget);
      expect(callsTo(app, 'POST', '/discard'), isEmpty);
      await tester.tap(find.text('Conserver'));
      await tester.pumpAndSettle();
      expect(callsTo(app, 'POST', '/discard'), isEmpty);
    });

    testWidgets(
      'rectification : motif trop court refusé, puis ouverture du rectificatif',
      (tester) async {
        final server = ReportsApi();
        server.reports[generatedId] = apiObject(
          'agency/reports/report_published',
        );
        final app = await pumpReports(
          tester,
          screen: Screen.report,
          size: _tall,
          server: server,
        );
        await _tapText(tester, 'Rectifier');
        await tester.enterText(find.byType(TextFormField), 'court');
        await _tapText(tester, 'Continuer');
        expect(find.textContaining('au moins 10 caractères'), findsOneWidget);
        expect(callsTo(app, 'POST', '/rectify'), isEmpty);
        await tester.enterText(
          find.byType(TextFormField),
          'Erreur sur les honoraires',
        );
        await _tapText(tester, 'Continuer');
        await _tapText(tester, 'Créer le rectificatif');
        expect(
          (callsTo(app, 'POST', '/rectify').single.body!
              as Map<String, Object?>)['reason'],
          'Erreur sur les honoraires',
        );
        expect(app.navigated.last.name, RouteName.agencyReport);
        expect((app.navigated.last.arguments! as ResourceArgs).id, rectifiedId);
      },
    );

    testWidgets('comptable : lecture seule, pas de publication, export CSV', (
      tester,
    ) async {
      final server = ReportsApi()..roles = 'agency/roles_accountant';
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        size: _tall,
        server: server,
      );
      expect(find.text('Publier'), findsNothing);
      await _tapText(tester, 'Exporter les écritures (CSV)');
      expect(app.sharer.shared.single.mimeType, 'text/csv');
      expect(app.sharer.shared.single.bytes, csvBytes);
    });

    testWidgets('export refusé sans double authentification : message clair', (
      tester,
    ) async {
      final server = ReportsApi()
        ..roles = 'agency/roles_accountant'
        ..overrides['DOWNLOAD /reporting/management-reports/$generatedId/lines.csv'] =
            problem(
              403,
              'two_factor_required',
              'Double authentification requise.',
            );
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        size: _tall,
        server: server,
      );
      await _tapText(tester, 'Exporter les écritures (CSV)');
      expect(app.sharer.shared, isEmpty);
      expect(find.textContaining('double authentification'), findsOneWidget);
    });

    testWidgets('fiche introuvable : erreur et nouvel essai', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        id: '01a29880-0000-7000-8000-000000000000',
      );
      expect(find.text('Compte rendu introuvable.'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
    });

    testWidgets('320 px : aucun débordement', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        size: _narrow,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('attestations', () {
    testWidgets('bail prérempli : formulaire prêt, émission et partage', (
      tester,
    ) async {
      final app = await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        size: _tall,
      );
      expect(find.text('BL-2026-76772'), findsOneWidget);
      await _tapText(tester, 'Générer l’attestation');
      final post = callsTo(app, 'POST', '/attestations').single;
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Attestation générée.'), findsOneWidget);
      expect(find.text('ATT-000001 émise'), findsOneWidget);
      await _tapText(tester, 'Partager');
      expect(app.sharer.shared.single.mimeType, 'application/pdf');
      expect(app.sharer.shared.single.fileName, 'ATT-000001.pdf');
    });

    testWidgets('sans bail : émission impossible, invitation à choisir', (
      tester,
    ) async {
      final app = await pumpReports(
        tester,
        screen: Screen.attestations,
        size: _tall,
      );
      expect(find.text('Choisir un bail'), findsOneWidget);
      final button = find.widgetWithText(
        ElevatedButton,
        'Générer l’attestation',
      );
      if (button.evaluate().isNotEmpty) {
        expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      }
      expect(callsTo(app, 'POST', '/attestations'), isEmpty);
    });

    testWidgets('choix d’un bail par recherche', (tester) async {
      await pumpReports(tester, screen: Screen.attestations, size: _tall);
      await _tapText(tester, 'Choisir un bail');
      expect(find.textContaining('BL-2026-76772'), findsOneWidget);
      await tester.tap(find.textContaining('BL-2026-76772'));
      await tester.pumpAndSettle();
      expect(find.text('Changer'), findsOneWidget);
    });

    testWidgets('aucun loyer payé : message du serveur sous le formulaire', (
      tester,
    ) async {
      final server = ReportsApi()
        ..overrides['POST /reporting/leases/$leaseId/attestations'] =
            apiProblem(
              'agency/reports/problem_attestation_nothing_paid',
              status: 422,
            );
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        server: server,
        size: _tall,
      );
      await _tapText(tester, 'Générer l’attestation');
      expect(find.textContaining('Aucun encaissement'), findsOneWidget);
      expect(find.text('Attestation générée.'), findsNothing);
    });

    testWidgets('comptable : lecture seule expliquée', (tester) async {
      final server = ReportsApi()..roles = 'agency/roles_accountant';
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        server: server,
        size: _tall,
      );
      expect(find.textContaining('réservée aux rôles'), findsOneWidget);
    });

    testWidgets('type domicile : champ de période remplacé par la date', (
      tester,
    ) async {
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        size: _tall,
      );
      await _tapText(tester, 'Attestation de domicile');
      expect(find.text('Situation à la date du jour'), findsOneWidget);
      expect(find.text('Mois dernier'), findsNothing);
    });

    testWidgets('320 px : aucun débordement', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.attestations,
        lease: leaseId,
        size: _narrow,
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
