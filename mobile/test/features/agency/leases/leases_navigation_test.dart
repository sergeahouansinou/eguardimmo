import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/leases/screens/lease_action_screen.dart';
import 'package:eguardimmo/features/agency/leases/screens/lease_form_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/leases_api.dart';
import 'support/leases_harness.dart';

void main() {
  group('navigation depuis le menu d’un bail', () {
    Future<void> openLease(WidgetTester tester, {String? lease}) async {
      final server = LeasesApi();
      if (lease != null) server.lease = lease;
      await openLeases(
        tester,
        server,
        path: RouteName.agencyLease,
        arguments: const ResourceArgs(leaseId),
        size: const Size(390, 2400),
      );
    }

    testWidgets('« Modifier le bail » d’un brouillon ouvre le formulaire', (
      tester,
    ) async {
      await openLease(tester, lease: 'agency/leases/lease_draft');
      await tapAndSettle(tester, find.text('Modifier le bail'));
      expect(find.byType(LeaseFormScreen), findsOneWidget);
    });

    testWidgets('« Réviser le loyer » ouvre l’écran d’action', (tester) async {
      await openLease(tester);
      await tapAndSettle(tester, find.text('Réviser le loyer'));
      expect(find.byType(LeaseActionScreen), findsOneWidget);
    });
  });
}
