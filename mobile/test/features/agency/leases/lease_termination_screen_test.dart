import 'dart:async';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/end_api.dart';
import 'support/leases_api.dart';
import 'support/leases_harness.dart';

Future<void> openTermination(
  WidgetTester tester,
  EndApi server, {
  int tab = 0,
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openLeases(
  tester,
  server,
  path: RouteName.agencyLeaseTermination,
  arguments: ResourceArgs(leaseId, tab: tab),
  size: size,
  textScale: textScale,
);

void main() {
  group('résiliation', () {
    testWidgets('chargement : squelette avant les données', (tester) async {
      final server = EndApi()..leaseGate = Completer<void>();
      final app = await openLeases(tester, server);
      RouterManager.go(
        app.router.navigator!,
        RouteName.agencyLeaseTermination,
        arguments: const ResourceArgs(leaseId),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Skeleton), findsOneWidget);
      server.leaseGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(Skeleton), findsNothing);
    });

    testWidgets('contenu : rappel du bail et feuille ouverte d’office', (
      tester,
    ) async {
      final server = EndApi();
      await openTermination(tester, server);
      expect(find.text('Résidence Les Tilleuls'), findsOneWidget);
      expect(find.text('Loyer mensuel'), findsOneWidget);
      expect(find.text('900,00\u00A0€'), findsOneWidget);
      expect(find.text('Solde du locataire'), findsOneWidget);
      expect(find.text('9\u202F062,37\u00A0€'), findsOneWidget);
      expect(find.text('Motif de résiliation'), findsOneWidget);
      for (final reason in [
        'Congé donné par le locataire',
        'Résiliation amiable',
        'Cas de force majeure',
      ]) {
        expect(find.text(reason), findsOneWidget);
      }
      expect(find.text('Continuer'), findsOneWidget);
      expect(server.writes, isEmpty);
    });

    testWidgets('validation : motif obligatoire, rien n’est envoyé', (
      tester,
    ) async {
      final server = EndApi();
      await openTermination(tester, server);
      await tapAndSettle(tester, find.text('Continuer'));
      expect(
        find.text('Sélectionnez un motif de résiliation.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets('contrôles non validés : résiliation forcée envoyée', (
      tester,
    ) async {
      final server = EndApi();
      await openTermination(tester, server);
      await tapAndSettle(tester, find.text('Résiliation amiable'));
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.text('Vérifications requises'), findsOneWidget);
      expect(find.text('Solde dû : 9\u202F062,37\u00A0€'), findsOneWidget);
      expect(find.text('Aucun état des lieux de sortie signé'), findsOneWidget);
      expect(find.text('1 demande du locataire à traiter'), findsOneWidget);
      await tapAndSettle(tester, find.text('Forcer la résiliation'));
      final calls = server.writesTo('POST', '${server.leasePath}/terminate');
      expect(calls, hasLength(1));
      expect(calls.single.body, {
        'lock_version': 4,
        'ends_on': '2026-11-15',
        'amicable': true,
        'termination_reason': 'Résiliation amiable',
        'requested_by': 'tenant',
      });
      expect(find.text('Locataire sorti avec succès'), findsOneWidget);
      expect(find.text('Vérifications requises'), findsNothing);
    });

    testWidgets('contrôles validés : « Tout est en ordre » puis confirmation', (
      tester,
    ) async {
      final server = EndApi()
        ..endBalance = 'agency/leases/end_balance_settled'
        ..inspections = 'agency/leases/end_inspections_exit_signed';
      server.script['GET /notice-requests'] = [apiEmptyPage()];
      await openTermination(tester, server);
      await tapAndSettle(tester, find.text('Fin de terme contractuelle'));
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.text('Tout est en ordre'), findsOneWidget);
      expect(find.text('Aucun solde dû'), findsOneWidget);
      await tapAndSettle(tester, find.text('Confirmer'));
      expect(
        server.writesTo('POST', '${server.leasePath}/terminate'),
        hasLength(1),
      );
    });

    testWidgets('trêve hivernale : confirmation exigée avant l’envoi', (
      tester,
    ) async {
      final server = EndApi();
      await openTermination(tester, server);
      await tapAndSettle(tester, find.text('Non-paiement des loyers'));
      expect(
        find.textContaining('Trêve hivernale du 1er novembre'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Continuer'));
      await tapAndSettle(tester, find.text('Forcer la résiliation'));
      expect(
        find.text('Confirmez la poursuite malgré la trêve hivernale.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
      await tapAndSettle(
        tester,
        find.text('Je confirme poursuivre malgré la trêve hivernale'),
      );
      await tapAndSettle(tester, find.text('Forcer la résiliation'));
      expect(
        server.writesTo('POST', '${server.leasePath}/terminate'),
        hasLength(1),
      );
    });

    testWidgets('refus du serveur : message affiché, feuille conservée', (
      tester,
    ) async {
      final server = EndApi();
      server.script['POST /leases/$leaseId/terminate'] = [
        LeasesApi.refusal('problem_notice_invalid', status: 422),
      ];
      await openTermination(tester, server);
      await tapAndSettle(tester, find.text('Résiliation amiable'));
      await tapAndSettle(tester, find.text('Continuer'));
      await tapAndSettle(tester, find.text('Forcer la résiliation'));
      expect(find.textContaining('délai légal'), findsOneWidget);
      expect(find.text('Forcer la résiliation'), findsOneWidget);
    });

    testWidgets('congé : validations puis envoi du préavis', (tester) async {
      final server = EndApi();
      await openTermination(tester, server, tab: 1);
      expect(find.text('Donner congé'), findsWidgets);
      await tapAndSettle(tester, find.text('Enregistrer le congé'));
      expect(
        find.text('Sélectionnez un motif et une date de réception du congé.'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Mutation professionnelle'));
      expect(
        find.textContaining('Préavis du locataire : 3 mois'),
        findsOneWidget,
      );
      await tapAndSettle(tester, find.text('Enregistrer le congé'));
      final calls = server.writesTo('POST', '${server.leasePath}/notice');
      expect(calls, hasLength(1));
      expect(calls.single.body, {
        'lock_version': 4,
        'notice_given_by': 'tenant',
        'notice_received_on': '2026-11-15',
        'notice_departure_on': null,
        'termination_reason': 'Mutation professionnelle',
        'replace': false,
      });
      expect(find.text('Congé enregistré avec succès'), findsOneWidget);
    });

    testWidgets('échec de chargement : message et Réessayer', (tester) async {
      final server = EndApi();
      server.script['GET /leases/$leaseId'] = [
        LeasesApi.refusal('problem_forbidden', status: 403),
      ];
      await openTermination(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('Réessayer'), findsNothing);
      expect(find.text('Continuer'), findsOneWidget);
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      final server = EndApi();
      await openTermination(
        tester,
        server,
        size: const Size(320, 900),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tapAndSettle(tester, find.text('Donner congé').last);
      expect(tester.takeException(), isNull);
    });
  });
}
