import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/leases/screens/lease_action_screen.dart';
import 'package:eguardimmo/features/agency/leases/screens/lease_form_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
  group('navigation depuis le menu d’un bail', () {
    Future<void> openMenu(WidgetTester tester) async {
      await openLeases(
        tester,
        LeasesApi(),
        path: RouteName.agencyLease,
        arguments: const ResourceArgs(leaseId),
      );
      await tapAndSettle(tester, find.byTooltip('Actions sur le bail'));
    }

    testWidgets('« Modifier le bail » ouvre le formulaire', (tester) async {
      await openMenu(tester);
      await tapAndSettle(tester, find.text('Modifier le bail'));
      expect(find.byType(LeaseFormScreen), findsOneWidget);
    });

    testWidgets('« Réviser le loyer » ouvre l’écran d’action', (tester) async {
      await openMenu(tester);
      await tapAndSettle(tester, find.text('Réviser le loyer'));
      expect(find.byType(LeaseActionScreen), findsOneWidget);
    });
  });
}
