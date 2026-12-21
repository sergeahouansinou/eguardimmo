import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'support/mandates_api.dart';
import 'support/mandates_harness.dart';

void main() {
  group('liste des mandants', () {
    testWidgets('affiche chaque mandant avec son état', (tester) async {
      await openMandates(tester, route: RouteName.agencyMandants);
      expect(find.text('SCI Delmas'), findsOneWidget);
      expect(find.text('Édouard Gillet'), findsOneWidget);
      expect(find.text('Actif'), findsWidgets);
      expect(find.text('Brouillon'), findsWidgets);
    });

    testWidgets('toucher un mandant ouvre sa fiche', (tester) async {
      final (app, _) = await openMandates(
        tester,
        route: RouteName.agencyMandants,
      );
      await tester.tap(find.text('SCI Delmas'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyMandants);
      expect(app.router.current.arguments, const ResourceArgs(mandantId));
      expect(find.text('Relevé du compte mandant'), findsOneWidget);
    });

    testWidgets('une liste en panne propose de réessayer', (tester) async {
      final server = MandatesApi()
        ..script['GET /reporting/mandants'] = [networkFailure()];
      await openMandates(
        tester,
        server: server,
        route: RouteName.agencyMandants,
      );
      expect(find.text('Réessayer'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('SCI Delmas'), findsOneWidget);
    });

    testWidgets('tient à 320 px sans débordement', (tester) async {
      await openMandates(
        tester,
        route: RouteName.agencyMandants,
        size: const Size(320, 2400),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('fiche mandant', () {
    Future<(Harness, MandatesApi)> open(
      WidgetTester tester, {
      MandatesApi? server,
      Size size = const Size(390, 3600),
      double textScale = 1,
    }) => openMandates(
      tester,
      server: server,
      route: RouteName.agencyMandants,
      arguments: const ResourceArgs(mandantId),
      size: size,
      textScale: textScale,
    );

    testWidgets('affiche identité, mandats, reversements et compte', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('SCI Delmas'), findsWidgets);
      expect(find.text('contact@delmas.example.test'), findsOneWidget);
      expect(find.textContaining('69002 Lyon'), findsOneWidget);
      expect(find.textContaining('1234'), findsOneWidget);
      expect(find.text('MD-2026-0001'), findsOneWidget);
      expect(find.text('MD-2025-0007'), findsOneWidget);
      expect(find.text('Lot RV-2026-12'), findsOneWidget);
      expect(find.text('Payé'), findsOneWidget);
    });

    testWidgets('ouvrir un mandat de la fiche mène à sa fiche', (tester) async {
      final (app, _) = await open(tester);
      await tester.tap(find.text('MD-2026-0001'));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyMandate);
      expect(app.router.current.arguments, const ResourceArgs(activeId));
    });

    testWidgets('le relevé est lu au serveur sur l’année en cours', (
      tester,
    ) async {
      final (_, server) = await open(tester);
      await tapText(tester, 'Relevé du compte mandant');
      final call = server.reads.singleWhere(
        (c) => c.path.endsWith('/statement'),
      );
      final year = DateTime.now().year;
      expect(call.query!['from'], '$year-01-01');
      expect(find.text('Loyer de décembre'), findsOneWidget);
      expect(find.text('Solde de clôture'), findsOneWidget);
    });

    testWidgets('un relevé en panne propose de réessayer', (tester) async {
      final server = MandatesApi()
        ..script['GET /reporting/mandants/$mandantId/statement'] = [
          networkFailure(),
        ];
      await open(tester, server: server);
      await tapText(tester, 'Relevé du compte mandant');
      expect(find.text('Réessayer'), findsOneWidget);
      await tapText(tester, 'Réessayer');
      expect(find.text('Loyer de décembre'), findsOneWidget);
    });

    testWidgets('tient à 320 px sans débordement', (tester) async {
      await open(tester, size: const Size(320, 3600), textScale: 1.3);
      expect(tester.takeException(), isNull);
    });
  });

  group('honoraires par défaut', () {
    testWidgets('un gestionnaire les consulte sans pouvoir les modifier', (
      tester,
    ) async {
      await openMandates(tester, route: RouteName.agencyMandateTerms);
      expect(
        find.textContaining('préremplissent chaque nouveau mandat'),
        findsOneWidget,
      );
      expect(find.text('Enregistrer'), findsNothing);
      expect(find.textContaining('Lecture seule'), findsOneWidget);
    });

    testWidgets('un administrateur les enregistre avec la version lue', (
      tester,
    ) async {
      final server = MandatesApi()..roles = 'agency/mandates/roles_admin';
      await openMandates(
        tester,
        server: server,
        route: RouteName.agencyMandateTerms,
      );
      await tapText(tester, 'Enregistrer');
      final call = server.writes.single;
      expect(call.method, 'PUT');
      expect(call.path, endsWith('/mandates/term-defaults'));
      expect(server.bodyOf(call)['lock_version'], 2);
      expect(find.text('Honoraires par défaut enregistrés.'), findsOneWidget);
    });

    testWidgets('l’absence de conditions est un état normal', (tester) async {
      final server = MandatesApi()
        ..roles = 'agency/mandates/roles_admin'
        ..script['GET /mandates/term-defaults'] = [
          mandatesProblem('problem_term_defaults_missing', 404),
        ];
      await openMandates(
        tester,
        server: server,
        route: RouteName.agencyMandateTerms,
      );
      expect(find.textContaining('pas encore défini'), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('un refus 422 s’affiche sous le champ concerné', (
      tester,
    ) async {
      final server = MandatesApi()
        ..roles = 'agency/mandates/roles_admin'
        ..script['PUT /mandates/term-defaults'] = [
          mandatesProblem('problem_validation', 422),
        ];
      await openMandates(
        tester,
        server: server,
        route: RouteName.agencyMandateTerms,
      );
      await tapText(tester, 'Enregistrer');
      expect(
        find.text('Le taux doit être compris entre 0 et 100 %.'),
        findsOneWidget,
      );
    });
  });
}
