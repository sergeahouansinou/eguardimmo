import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_action_args.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
  group('actions', () {
    testWidgets('résiliation après préavis : dernier jour + 1 envoyé', (
      tester,
    ) async {
      final server = LeasesApi()..lease = 'agency/leases/lease_notice';
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseAction,
        arguments: const LeaseActionArgs(
          kind: LeaseActionKind.terminate,
          leaseId: leaseId,
        ),
      );
      expect(find.text('Dernier jour d’occupation'), findsOneWidget);
      await tapAndSettle(tester, find.text('Résilier le bail').last);
      final call = server.writesTo('POST', '${server.leasePath}/terminate');
      expect(call, hasLength(1));
      expect(call.single.body, {
        'lock_version': 4,
        'ends_on': '2027-01-21',
        'amicable': false,
        'termination_reason': null,
        'requested_by': null,
      });
    });

    testWidgets('résiliation sans préavis : motif obligatoire', (tester) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseAction,
        arguments: const LeaseActionArgs(
          kind: LeaseActionKind.terminate,
          leaseId: leaseId,
        ),
      );
      await tapAndSettle(tester, find.text('Résilier le bail').last);
      expect(find.textContaining('dernier jour'), findsWidgets);
      expect(server.writes, isEmpty);
    });

    testWidgets('révision : montant par composante envoyé en unités mineures', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseAction,
        arguments: const LeaseActionArgs(
          kind: LeaseActionKind.revision,
          leaseId: leaseId,
        ),
      );
      await enterInto(tester, '850,00', '872,50');
      await tapAndSettle(tester, find.text('Enregistrer'));
      final call = server.writesTo('POST', '${server.leasePath}/terms/revise');
      expect(call, hasLength(1));
      final body = call.single.body! as Map<String, Object?>;
      expect(body['reason'], 'revision');
      expect(body['changes'], [
        {'component_term_id': rentTermId, 'amount': 87250, 'close': false},
      ]);
    });

    testWidgets('renouvellement : durée obligatoire puis envoi', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseAction,
        arguments: const LeaseActionArgs(
          kind: LeaseActionKind.renew,
          leaseId: leaseId,
        ),
      );
      await tapAndSettle(tester, find.text('Renouveler').last);
      expect(find.textContaining('entre 1 et 120 mois'), findsOneWidget);
      await enterInto(tester, '36', '36');
      await tapAndSettle(tester, find.text('Renouveler').last);
      final call = server.writesTo('POST', '${server.leasePath}/renew');
      expect(call.single.body, containsPair('duration_months', 36));
    });

    testWidgets('préavis : motif obligatoire puis envoi', (tester) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseAction,
        arguments: const LeaseActionArgs(
          kind: LeaseActionKind.notice,
          leaseId: leaseId,
        ),
      );
      await tapAndSettle(tester, find.text('Enregistrer le préavis').last);
      expect(find.textContaining('motif du congé'), findsOneWidget);
      await enterInto(
        tester,
        'Mutation professionnelle',
        'Mutation professionnelle',
      );
      await tapAndSettle(tester, find.text('Enregistrer le préavis').last);
      final call = server.writesTo('POST', '${server.leasePath}/notice');
      expect(call.single.body, containsPair('notice_given_by', 'tenant'));
    });

    testWidgets('accusé de réception d’une demande de congé', (tester) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseAction,
        arguments: const LeaseActionArgs(
          kind: LeaseActionKind.acknowledgeNotice,
          leaseId: leaseId,
          targetId: noticeRequestId,
        ),
      );
      await tapAndSettle(tester, find.text('Accuser réception').last);
      expect(
        server.writesTo(
          'POST',
          '${server.base}/notice-requests/$noticeRequestId/acknowledge',
        ),
        hasLength(1),
      );
    });

    testWidgets('une action sans cible valide est refusée', (tester) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseAction,
        arguments: const LeaseActionArgs(
          kind: LeaseActionKind.endUnit,
          leaseId: leaseId,
        ),
      );
      expect(find.text('Mettre fin'), findsNothing);
      expect(server.writes, isEmpty);
    });
  });

  group('formulaire', () {
    testWidgets('assistant : lot, régime, locataire, composante, début', (
      tester,
    ) async {
      final server = LeasesApi();
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseForm,
        arguments: const LeaseFormArgs(
          unit: UnitOption(
            id: unitId,
            reference: 'A12',
            propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
            propertyName: 'Résidence Les Tilleuls',
          ),
        ),
      );
      expect(find.textContaining('Étape 1 sur 3'), findsOneWidget);
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.text('Choisissez le régime du bail.'), findsOneWidget);
      await tapAndSettle(tester, find.text('Choisir'));
      await tapAndSettle(tester, find.textContaining('Logement vide'));
      await tapAndSettle(tester, find.text('Ajouter : locataire'));
      await tapAndSettle(tester, find.text('Awa Diallo').last);
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.textContaining('Étape 2 sur 3'), findsOneWidget);
      await tapAndSettle(tester, find.text('Ajouter une composante'));
      await tapAndSettle(tester, find.text('Loyer').last);
      await enterInto(tester, '850,00', '850');
      await tapAndSettle(tester, find.text('Continuer'));
      expect(find.textContaining('Étape 3 sur 3'), findsOneWidget);
      await tapAndSettle(tester, find.text('Créer le bail'));
      expect(find.text('Indiquez la date de début.'), findsOneWidget);
      expect(server.writesTo('POST', '${server.base}/leases'), isEmpty);
    });

    testWidgets('bail signé : une seule page et erreur 422 sous la note', (
      tester,
    ) async {
      final server = LeasesApi();
      server.script['PATCH /leases/$leaseId'] = [
        LeasesApi.refusal('problem_validation_note', status: 422),
      ];
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseForm,
        arguments: const ResourceArgs(leaseId),
      );
      expect(find.textContaining('Étape'), findsNothing);
      await enterInto(
        tester,
        'Conditions particulières, remarques',
        'Nouvelle note',
      );
      await tapAndSettle(tester, find.text('Enregistrer'));
      expect(find.text('La note est trop longue.'), findsOneWidget);
      final patch = server.writesTo('PATCH', server.leasePath);
      expect(patch.single.body, containsPair('note', 'Nouvelle note'));
    });

    testWidgets('pays sans régime : message et création bloquée', (
      tester,
    ) async {
      final server = LeasesApi();
      server.script['GET /leases/regimes'] = [
        LeasesApi.refusal('problem_jurisdiction', status: 422),
      ];
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLeaseForm,
        arguments: const LeaseFormArgs(
          unit: UnitOption(
            id: unitId,
            reference: 'A12',
            propertyId: '01a1ef81-c400-7000-8000-0000000000d1',
            propertyName: 'Résidence Les Tilleuls',
          ),
        ),
      );
      expect(
        find.textContaining('Aucun régime de bail n’est disponible'),
        findsOneWidget,
      );
      final next = find.widgetWithText(FilledButton, 'Continuer');
      if (next.evaluate().isNotEmpty) {
        expect(tester.widget<FilledButton>(next).onPressed, isNull);
      }
    });
  });
}
