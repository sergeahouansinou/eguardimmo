import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/widgets/app_choice_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
  group('liste', () {
    testWidgets('affiche les baux, filtres serveur et bouton de création', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLeases(tester, server);
      expect(find.text('BAIL-2026-0001'), findsOneWidget);
      expect(find.text('BAIL-2022-0009'), findsOneWidget);
      expect(find.byTooltip('Nouveau bail'), findsOneWidget);
      await tapAndSettle(
        tester,
        find.widgetWithText(AppChoiceChip, 'En cours'),
      );
      final lists = server.reads.where((c) => c.path.endsWith('/leases'));
      expect(lists.last.query?['phase'], 'running');
    });

    testWidgets('liste vide : message et pas de ligne', (tester) async {
      final server = LeasesApi()
        ..page = apiEmptyPage()
        ..pageNext = apiEmptyPage();
      await openLeases(tester, server);
      expect(find.textContaining('Aucun bail'), findsOneWidget);
    });

    testWidgets('erreur de chargement : message et nouvel essai', (
      tester,
    ) async {
      final server = LeasesApi();
      server.script['GET /leases'] = [
        LeasesApi.refusal('problem_forbidden', status: 403),
      ];
      await openLeases(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('BAIL-2026-0001'), findsOneWidget);
    });

    testWidgets('comptable : lecture seule, pas de création', (tester) async {
      final server = LeasesApi()..roles = 'agency/roles_accountant';
      await openLeases(tester, server);
      expect(find.text('BAIL-2026-0001'), findsOneWidget);
      expect(find.byTooltip('Nouveau bail'), findsNothing);
    });
  });

  group('fiche', () {
    testWidgets('onglets Résumé, Loyer, Parties, Lots, Documents, Suivi', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLeases(tester, server);
      await tapAndSettle(tester, find.text('BAIL-2026-0001'));
      expect(find.text('Bail BAIL-2026-0001'), findsOneWidget);
      await tapAndSettle(tester, find.text('Loyer'));
      expect(find.text('Composantes en vigueur'), findsOneWidget);
      expect(find.text('Dépôt de garantie'), findsWidgets);
      await tapAndSettle(tester, find.text('Parties'));
      expect(find.text('Awa Diallo'), findsWidgets);
      expect(find.textContaining('Plafond'), findsOneWidget);
      await tapAndSettle(tester, find.text('Lots'));
      expect(find.text('Résidence Les Tilleuls · A12'), findsWidgets);
      await tapAndSettle(tester, find.text('Documents'));
      expect(find.text('Fiche du bail (PDF)'), findsOneWidget);
      expect(find.text('Diagnostic'), findsOneWidget);
      expect(find.text('Courrier'), findsNothing);
      await tapAndSettle(tester, find.text('Suivi'));
      expect(find.text('Demandes de congé'), findsOneWidget);
      expect(find.textContaining('MAIF'), findsOneWidget);
    });

    testWidgets('la fiche PDF est lue via GET leases/{id}/contract', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLease,
        arguments: const ResourceArgs(leaseId),
      );
      await tapAndSettle(tester, find.text('Documents'));
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      try {
        await tapAndSettle(tester, find.text('Fiche du bail (PDF)'));
      } finally {
        FlutterError.onError = previous;
      }
      expect(
        errors.map((e) => e.exception.toString()),
        everyElement(contains('PdfRenderer')),
      );
      expect(
        server.downloads.map((c) => c.path),
        contains('${server.leasePath}/contract'),
      );
    });

    testWidgets('comptable : ni Documents ni Suivi, aucune écriture', (
      tester,
    ) async {
      final server = LeasesApi()..roles = 'agency/roles_accountant';
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLease,
        arguments: const ResourceArgs(leaseId),
      );
      expect(find.text('Parties'), findsOneWidget);
      expect(find.text('Documents'), findsNothing);
      expect(find.text('Suivi'), findsNothing);
      expect(find.byTooltip('Actions sur le bail'), findsNothing);
      expect(server.reads.where((c) => c.path.endsWith('/insurance')), isEmpty);
      await tapAndSettle(tester, find.text('Parties'));
      expect(find.textContaining('Ajouter une partie'), findsNothing);
    });

    testWidgets('menu d’actions d’un bail signé en cours', (tester) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLease,
        arguments: const ResourceArgs(leaseId),
      );
      await tapAndSettle(tester, find.byTooltip('Actions sur le bail'));
      for (final title in [
        'Modifier le bail',
        'Réviser le loyer',
        'Avenant',
        'Enregistrer un préavis',
        'Résilier le bail',
        'Renouveler le bail',
        'Dupliquer le bail',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('Signer le bail'), findsNothing);
    });

    testWidgets('brouillon : pied « Signer le bail » et menu d’annulation', (
      tester,
    ) async {
      final server = LeasesApi()..lease = 'agency/leases/lease_draft';
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLease,
        arguments: const ResourceArgs(leaseId),
      );
      expect(find.text('Signer le bail'), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip('Actions sur le bail'));
      expect(find.text('Annuler le brouillon'), findsOneWidget);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLease,
        arguments: const ResourceArgs(leaseId),
        size: const Size(320, 640),
        textScale: 1.6,
      );
      expect(tester.takeException(), isNull);
      for (final tab in ['Loyer', 'Parties', 'Lots', 'Documents', 'Suivi']) {
        await tapAndSettle(tester, find.text(tab));
        expect(tester.takeException(), isNull);
      }
    });
  });
}
