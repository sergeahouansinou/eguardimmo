import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
  group('formulaire', () {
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
  });
}
