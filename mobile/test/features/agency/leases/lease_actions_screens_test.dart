import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_action_args.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
  group('actions', () {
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
}
