import 'dart:async';

import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/services/api_client.dart';
import 'package:eguardimmo/features/agency/leases/widgets/form/new_contact_sheet.dart';
import 'package:eguardimmo/features/agency/shared/lookup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../helpers/agency_api.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
  group('formulaire', () {
    testWidgets('nouveau contact : e-mail invalide refusé sans appel', (
      tester,
    ) async {
      final server = LeasesApi();
      final app = await openLeases(tester, server);
      final context = app.router.navigator!.context;
      unawaited(
        showNewContactSheet(
          context,
          lookup: LookupService(context.read<ApiClient>()),
          organization: agencyOrgId,
        ),
      );
      await tester.pumpAndSettle();
      await enterInto(tester, 'Awa', 'Awa');
      await enterInto(tester, 'Diallo', 'Diallo');
      await enterInto(tester, 'awa.diallo@exemple.fr', 'awa@');
      await tapAndSettle(tester, find.text('Créer le contact'));
      expect(find.text('Adresse e-mail invalide'), findsOneWidget);
      expect(server.writes, isEmpty);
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
  });
}
