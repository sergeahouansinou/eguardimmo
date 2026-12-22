import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/leases/models/lease_action_args.dart';
import 'package:eguardimmo/features/agency/shared/lookup_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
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
