import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/money/money_route_names.dart';
import 'package:eguardimmo/features/agency/money/rent/rent_route_names.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rent_fixtures.dart';
import 'rent_harness.dart';

void main() {
  testWidgets('loyers du mois : totaux, onglets et échéance à 320 px', (
    tester,
  ) async {
    await openRent(tester, MoneyRoutes.rentOverview);
    expect(tester.takeException(), isNull);
    expect(find.text('Camille Hernandez'), findsWidgets);
    expect(find.textContaining('350'), findsWidgets);
  });

  testWidgets('loyers du mois : texte agrandi sans débordement', (
    tester,
  ) async {
    await openRent(tester, MoneyRoutes.rentOverview, textScale: 1.6);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'bail : solde, génération et remboursement visibles selon les rôles',
    (tester) async {
      final server = RentApi()..balanceBody = balanceJson(advance: 5000);
      await openRent(
        tester,
        RentRoutes.lease,
        arguments: const ResourceArgs(leaseId),
        server: server,
      );
      expect(find.text('Générer les échéances'), findsOneWidget);
      expect(find.text('Rembourser l’avance'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('bail : rôle sans droit de remboursement, bouton absent', (
    tester,
  ) async {
    final server = RentApi()
      ..balanceBody = balanceJson(advance: 5000)
      ..rolesBody = rolesJson(refunds: 'none');
    await openRent(
      tester,
      RentRoutes.lease,
      arguments: const ResourceArgs(leaseId),
      server: server,
    );
    expect(find.text('Rembourser l’avance'), findsNothing);
  });
}
