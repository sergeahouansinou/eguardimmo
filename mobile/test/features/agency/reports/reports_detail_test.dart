import 'dart:async';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/reports/models/hub_period.dart';
import 'package:eguardimmo/features/agency/reports/models/report_exports.dart';
import 'package:eguardimmo/features/agency/reports/models/report_kind.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';
import '../money/select_helper.dart';
import 'reports_harness.dart';

const _tall = Size(390, 2400);

String _money(String text) => text
    .replaceAllMapped(RegExp(r'(\d) (?=\d)'), (m) => '${m[1]}\u202f')
    .replaceAll(' €', '\u00a0€');

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) =>
    _tap(tester, find.text(text));

Future<void> _openExport(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Exporter'));
  await tester.pumpAndSettle();
}

void main() {
  group('rapport 185 : chiffres de l’agence', () {
    testWidgets('loyers et dépenses : chiffres clés et détail par mois', (
      tester,
    ) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.revenue,
        size: _tall,
      );
      expect(find.text('Rapport'), findsOneWidget);
      expect(find.text('Sept. 2026 – nov. 2026'), findsOneWidget);
      expect(find.text('Revenus'), findsWidgets);
      expect(find.text(_money('10 665,00 €')), findsOneWidget);
      expect(find.text(_money('1 300,00 €')), findsOneWidget);
      expect(find.text(_money('9 365,00 €')), findsOneWidget);
      expect(find.text('12,2 %'), findsOneWidget);
      expect(find.text('Montants en €'), findsOneWidget);
      expect(find.text('Oct. 2026'), findsOneWidget);
      expect(find.text(_money('3 625,00')), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.byTooltip('Exporter'), findsOneWidget);
      expect(find.text('Publier'), findsNothing);
    });

    testWidgets('impayés : balance âgée par ancienneté', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.aging,
        size: _tall,
      );
      expect(find.text('Impayés par ancienneté'), findsOneWidget);
      expect(find.text('Critique'), findsOneWidget);
      expect(find.text('Instantané au 15 nov. 2026'), findsOneWidget);
      expect(find.text('Total impayé'), findsOneWidget);
      expect(find.text(_money('2 150,00 €')), findsOneWidget);
      expect(find.text('0 – 30 jours'), findsOneWidget);
      expect(find.text(_money('1 200,00')), findsOneWidget);
      expect(find.text('55,8 %'), findsOneWidget);
      expect(find.text('100,0 %'), findsOneWidget);
      expect(find.text('Mois'), findsNothing);
    });

    testWidgets('occupation : taux moyen et détail par mois', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.occupancy,
        size: _tall,
      );
      expect(find.text('Occupation des lots'), findsOneWidget);
      expect(find.text('Taux moyen'), findsOneWidget);
      expect(find.text('75,3 %'), findsNWidgets(2));
      expect(find.text('2 lots suivis'), findsOneWidget);
      expect(find.text('Moyenne'), findsOneWidget);
    });

    testWidgets('chargement : rien n’est affiché avant la réponse', (
      tester,
    ) async {
      final revenue = Completer<Object?>();
      final server = ReportsApi()
        ..overrides['GET /reporting/finance/revenue-expenses'] = revenue.future;
      await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.revenue,
        size: _tall,
        server: server,
        settle: false,
      );
      expect(find.text('Rapport'), findsOneWidget);
      expect(find.text('Net avant financement'), findsNothing);
      expect(find.text('Réessayer'), findsNothing);
      revenue.complete(apiFixture('agency/reports/analytics/revenue_expenses'));
      await tester.pumpAndSettle();
      expect(find.text('Net avant financement'), findsOneWidget);
    });

    testWidgets('erreur du serveur : message puis nouvel essai', (
      tester,
    ) async {
      final server = ReportsApi()
        ..overrides['GET /reporting/finance/aging'] = problem(
          500,
          'server_error',
          'Erreur du serveur.',
        );
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.aging,
        size: _tall,
        server: server,
      );
      expect(find.text('Total impayé'), findsNothing);
      expect(find.text('Réessayer'), findsOneWidget);
      server.overrides.clear();
      await _tapText(tester, 'Réessayer');
      expect(find.text('Total impayé'), findsOneWidget);
      expect(callsTo(app, 'GET', '/finance/aging'), hasLength(2));
    });

    testWidgets('période : le choix relit les chiffres sur la plage', (
      tester,
    ) async {
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.revenue,
        period: HubPeriod.month,
        size: _tall,
      );
      expect(callsTo(app, 'GET', '/finance/revenue-expenses').single.query, {
        'from': '2026-12-01',
        'to': '2026-12-31',
      });
      await _tapText(tester, '3 mois');
      expect(callsTo(app, 'GET', '/finance/revenue-expenses').last.query, {
        'from': '2026-10-01',
        'to': '2026-12-31',
      });
    });

    testWidgets('onglets : passage d’un rapport à l’autre', (tester) async {
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.revenue,
        size: _tall,
      );
      expect(callsTo(app, 'GET', '/finance/aging'), isEmpty);
      await choose(tester, 'Type de rapport', 'Impayés');
      expect(find.text('Impayés par ancienneté'), findsOneWidget);
      expect(callsTo(app, 'GET', '/finance/aging'), hasLength(1));
      await choose(tester, 'Type de rapport', 'Occupation');
      expect(find.text('Occupation des lots'), findsOneWidget);
      await choose(tester, 'Type de rapport', 'Compte rendu');
      expect(find.text('William Gimenez'), findsOneWidget);
    });

    testWidgets('onglet Compte rendu sans compte rendu ouvert : invitation', (
      tester,
    ) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.revenue,
        id: null,
        size: _tall,
      );
      await choose(tester, 'Type de rapport', 'Compte rendu');
      expect(find.text('Aucun compte rendu'), findsOneWidget);
      expect(find.text('Générer'), findsNothing);
    });

    testWidgets('export des loyers et dépenses : CSV partagé', (tester) async {
      final server = ReportsApi()
        ..overrides['DOWNLOAD /reporting/agency-analytics/export'] = csvBytes;
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.revenue,
        size: _tall,
        server: server,
      );
      await _openExport(tester);
      expect(find.text('Exporter ce rapport'), findsOneWidget);
      await _tapText(tester, 'Loyers et dépenses (CSV)');
      expect(app.sharer.shared.single.mimeType, 'text/csv');
      expect(app.sharer.shared.single.bytes, csvBytes);
    });

    testWidgets('occupation : aucun export proposé', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.occupancy,
        size: _tall,
      );
      expect(find.byTooltip('Exporter'), findsNothing);
      expect(find.text('Exporter'), findsNothing);
    });

    testWidgets('balance âgée : aucun export proposé', (tester) async {
      await pumpReports(
        tester,
        screen: Screen.report,
        kind: ReportKind.aging,
        size: _tall,
      );
      expect(find.byTooltip('Exporter'), findsNothing);
      expect(find.text('Exporter'), findsNothing);
    });

    for (final kind in [
      ReportKind.revenue,
      ReportKind.aging,
      ReportKind.occupancy,
    ]) {
      for (final (size, scale) in [
        (const Size(375, 700), 1.0),
        (const Size(320, 640), 2.0),
      ]) {
        testWidgets('${kind.label} à ${size.width.toInt()} px, texte à '
            '${(scale * 100).toInt()} % : aucun débordement', (tester) async {
          await pumpReports(
            tester,
            screen: Screen.report,
            kind: kind,
            size: size,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('rapport 185 : compte rendu de gestion', () {
    testWidgets('généré : totaux, lignes et actions de publication', (
      tester,
    ) async {
      await pumpReports(tester, screen: Screen.report, size: _tall);
      expect(find.text('William Gimenez'), findsOneWidget);
      expect(find.text('Généré'), findsOneWidget);
      expect(
        find.text('Compte rendu de gestion · novembre 2026'),
        findsOneWidget,
      );
      expect(find.text('Loyers encaissés'), findsOneWidget);
      expect(find.text(_money('700,00 €')), findsOneWidget);
      expect(find.text('Solde de clôture'), findsOneWidget);
      expect(
        find.textContaining('Encaissement transfer du bail'),
        findsOneWidget,
      );
      expect(find.text('Publier'), findsOneWidget);
      expect(find.text('Aperçu du PDF (projet)'), findsOneWidget);
      expect(find.text('Programmer la publication'), findsOneWidget);
      expect(find.text('Modifier le contenu'), findsOneWidget);
      expect(find.text('Abandonner'), findsOneWidget);
      expect(find.textContaining('Lecture seule'), findsNothing);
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
      expect(find.text('Brouillon'), findsOneWidget);
      expect(find.text('Publier'), findsNothing);
      expect(find.textContaining('PDF'), findsNothing);
      await _tapText(tester, 'Générer');
      expect(find.text('Générer ce compte rendu ?'), findsOneWidget);
      await tester.tap(find.text('Générer').last);
      await tester.pumpAndSettle();
      expect(callsTo(app, 'POST', '/generate'), hasLength(1));
      expect(find.text('Compte rendu généré.'), findsOneWidget);
    });

    testWidgets('brouillon : export refusé tant qu’il n’est pas généré', (
      tester,
    ) async {
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        id: draftId,
        size: _tall,
      );
      await _openExport(tester);
      await _tapText(tester, 'Compte rendu (PDF)');
      expect(app.sharer.shared, isEmpty);
      expect(find.text(ReportExports.noDocument), findsOneWidget);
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

    testWidgets('abandon confirmé : écriture puis état du serveur', (
      tester,
    ) async {
      final app = await pumpReports(tester, screen: Screen.report, size: _tall);
      await _tapText(tester, 'Abandonner');
      await tester.tap(find.text('Abandonner').last);
      await tester.pumpAndSettle();
      expect(callsTo(app, 'POST', '/discard'), hasLength(1));
      expect(find.text('Compte rendu abandonné.'), findsOneWidget);
      expect(find.text('Abandonné'), findsOneWidget);
    });

    testWidgets('programmation : jour futur, confirmation, état programmé', (
      tester,
    ) async {
      final app = await pumpReports(tester, screen: Screen.report, size: _tall);
      await _tapText(tester, 'Programmer la publication');
      await _tapText(tester, 'Choisir le jour');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Continuer');
      expect(find.text('Programmer la publication ?'), findsOneWidget);
      expect(callsTo(app, 'POST', '/publish'), isEmpty);
      await _tapText(tester, 'Confirmer la programmation');
      final post = callsTo(app, 'POST', '/publish').single;
      final moment = DateTime.parse(
        (post.body! as Map<String, Object?>)['scheduled_for']! as String,
      ).toLocal();
      expect(moment, DateTime(2026, 12, 22, 9));
      expect(post.headers!['Idempotency-Key'], isNotEmpty);
      expect(find.text('Publication programmée.'), findsOneWidget);
      expect(find.text('Annuler la programmation'), findsOneWidget);
      expect(find.textContaining('Publication programmée le'), findsOneWidget);
    });

    testWidgets('programmation sans jour choisi : rien n’est envoyé', (
      tester,
    ) async {
      final app = await pumpReports(tester, screen: Screen.report, size: _tall);
      await _tapText(tester, 'Programmer la publication');
      await _tapText(tester, 'Continuer');
      expect(find.text('Programmer la publication ?'), findsNothing);
      expect(callsTo(app, 'POST', '/publish'), isEmpty);
    });

    testWidgets('annulation d’une programmation : confirmation puis écriture', (
      tester,
    ) async {
      final server = ReportsApi();
      server.reports[generatedId] = apiObject(
        'agency/reports/report_scheduled',
      );
      final app = await pumpReports(
        tester,
        screen: Screen.report,
        size: _tall,
        server: server,
      );
      expect(find.textContaining('Publication programmée le'), findsOneWidget);
      await _tapText(tester, 'Annuler la programmation');
      expect(find.text('Annuler la programmation ?'), findsOneWidget);
      expect(callsTo(app, 'DELETE', '/schedule'), isEmpty);
      await tester.tap(find.text('Annuler la programmation').last);
      await tester.pumpAndSettle();
      expect(callsTo(app, 'DELETE', '/schedule'), hasLength(1));
      expect(find.text('Programmation annulée.'), findsOneWidget);
    });

    testWidgets('modification du contenu : écriture avec la version lue', (
      tester,
    ) async {
      final app = await pumpReports(tester, screen: Screen.report, size: _tall);
      await _tapText(tester, 'Modifier le contenu');
      expect(find.text('Contenu du compte rendu'), findsOneWidget);
      await _tapText(tester, 'Enregistrer');
      final patch = callsTo(
        app,
        'PATCH',
        '/management-reports/$generatedId',
      ).single;
      expect((patch.body! as Map<String, Object?>)['lock_version'], isNotNull);
      expect(find.text('Compte rendu mis à jour.'), findsOneWidget);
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

    testWidgets('publié : PDF et export des lignes, pas d’action d’édition', (
      tester,
    ) async {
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
      expect(find.text('Publié'), findsWidgets);
      expect(find.text('Voir le PDF'), findsOneWidget);
      expect(find.text('Modifier le contenu'), findsNothing);
      expect(find.text('Abandonner'), findsNothing);
      await _openExport(tester);
      await _tapText(tester, 'Compte rendu (PDF)');
      expect(app.sharer.shared.single.mimeType, 'application/pdf');
      expect(app.sharer.shared.single.bytes, pdfBytes);
    });

    testWidgets('comptable : pas de publication, export CSV des lignes', (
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
      expect(find.text('Programmer la publication'), findsNothing);
      await _openExport(tester);
      await _tapText(tester, 'Lignes du compte rendu (CSV)');
      expect(app.sharer.shared.single.mimeType, 'text/csv');
      expect(app.sharer.shared.single.bytes, csvBytes);
    });

    testWidgets('lecture seule : note explicative, aucune action d’édition', (
      tester,
    ) async {
      final server = ReportsApi()..overrides['GET /roles'] = readOnlyRoles();
      await pumpReports(
        tester,
        screen: Screen.report,
        size: _tall,
        server: server,
      );
      expect(find.textContaining('Lecture seule'), findsOneWidget);
      expect(find.text('Modifier le contenu'), findsNothing);
      expect(find.text('Abandonner'), findsNothing);
      expect(find.text('Publier'), findsNothing);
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
      await _openExport(tester);
      await _tapText(tester, 'Lignes du compte rendu (CSV)');
      expect(app.sharer.shared, isEmpty);
      expect(find.text(ReportExports.twoFactor), findsOneWidget);
    });

    testWidgets('relevé du compte propriétaire : fichier du serveur', (
      tester,
    ) async {
      final app = await pumpReports(tester, screen: Screen.report, size: _tall);
      await _openExport(tester);
      await _tapText(tester, 'Relevé du compte propriétaire (CSV)');
      expect(app.sharer.shared.single.mimeType, 'text/csv');
      expect(app.sharer.shared.single.bytes, csvBytes);
      final call = app.api.calls.lastWhere((c) => c.method == 'DOWNLOAD');
      final uri = Uri.parse(call.path);
      expect(uri.path, endsWith('/reporting/mandants/$mandantId/statement'));
      expect(uri.queryParameters['format'], 'csv');
      expect(uri.queryParameters['from'], matches(r'^\d{4}-\d{2}-\d{2}$'));
      expect(uri.queryParameters['to'], matches(r'^\d{4}-\d{2}-\d{2}$'));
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

    for (final (size, scale) in [
      (const Size(375, 700), 1.0),
      (const Size(320, 640), 2.0),
    ]) {
      testWidgets('généré à ${size.width.toInt()} px, texte à '
          '${(scale * 100).toInt()} % : aucun débordement', (tester) async {
        await pumpReports(
          tester,
          screen: Screen.report,
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
