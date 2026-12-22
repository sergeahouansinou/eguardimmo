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

Future<void> openRenewal(
  WidgetTester tester,
  EndApi server, {
  Size size = const Size(390, 1600),
  double textScale = 1,
}) => openLeases(
  tester,
  server,
  path: RouteName.agencyLeaseRenewal,
  arguments: const ResourceArgs(leaseId),
  size: size,
  textScale: textScale,
);

Finder amountField(int index) => find.byType(TextField).at(index);

void main() {
  group('renouvellement', () {
    testWidgets('chargement : squelette avant les données', (tester) async {
      final server = EndApi()..leaseGate = Completer<void>();
      final app = await openLeases(tester, server);
      RouterManager.go(
        app.router.navigator!,
        RouteName.agencyLeaseRenewal,
        arguments: const ResourceArgs(leaseId),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Skeleton), findsOneWidget);
      server.leaseGate!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('contenu : terme actuel et feuille pré-remplie', (
      tester,
    ) async {
      final server = EndApi();
      await openRenewal(tester, server);
      expect(find.text('Loyer actuel'), findsOneWidget);
      expect(find.text('850,00\u00A0€ + 50,00\u00A0€'), findsOneWidget);
      expect(find.text('Renouveler le bail'), findsWidgets);
      expect(find.text('36 mois'), findsOneWidget);
      expect(find.text('1 janv. 2029'), findsOneWidget);
      expect(find.text('31 déc. 2031'), findsOneWidget);
      expect(find.text('900,00\u00A0€'), findsOneWidget);
      expect(find.text('+0 %'), findsOneWidget);
    });

    testWidgets('durée : la fin du nouveau terme suit le choix', (
      tester,
    ) async {
      final server = EndApi();
      await openRenewal(tester, server);
      await tapAndSettle(tester, find.text('12 mois'));
      expect(find.text('31 déc. 2029'), findsOneWidget);
    });

    testWidgets('loyer invalide : message, rien n’est envoyé', (tester) async {
      final server = EndApi();
      await openRenewal(tester, server);
      await tester.enterText(amountField(0), '0');
      await tapAndSettle(tester, find.text('Renouveler'));
      expect(
        find.text('Indiquez un montant de loyer supérieur à 0.'),
        findsOneWidget,
      );
      expect(server.writes, isEmpty);
    });

    testWidgets(
      'envoi : nouveau loyer en unités mineures, composante du terme',
      (tester) async {
        final server = EndApi();
        await openRenewal(tester, server);
        await tester.enterText(amountField(0), '870,00');
        await tester.pumpAndSettle();
        expect(find.text('+2,4 %'), findsOneWidget);
        await tapAndSettle(tester, find.text('Renouveler'));
        final calls = server.writesTo('POST', '${server.leasePath}/renew');
        expect(calls, hasLength(1));
        expect(calls.single.body, {
          'lock_version': 4,
          'duration_months': 36,
          'changes': [
            {
              'component_term_id': rentComponentId,
              'amount': 87000,
              'close': false,
            },
          ],
        });
        expect(find.text('Bail renouvelé avec succès'), findsOneWidget);
      },
    );

    testWidgets('sans changement de montant : seule la durée est envoyée', (
      tester,
    ) async {
      final server = EndApi();
      await openRenewal(tester, server);
      await tapAndSettle(tester, find.text('24 mois'));
      await tapAndSettle(tester, find.text('Renouveler'));
      final call = server.writesTo('POST', '${server.leasePath}/renew');
      expect(call.single.body, {'lock_version': 4, 'duration_months': 24});
    });

    testWidgets('refus du serveur : message affiché, feuille conservée', (
      tester,
    ) async {
      final server = EndApi();
      server.script['POST /leases/$leaseId/renew'] = [
        LeasesApi.refusal('problem_validation', status: 422),
      ];
      await openRenewal(tester, server);
      await tapAndSettle(tester, find.text('Renouveler'));
      expect(find.text('Renouveler'), findsOneWidget);
      expect(find.text('Bail renouvelé avec succès'), findsNothing);
    });

    testWidgets('échec de chargement : message et Réessayer', (tester) async {
      final server = EndApi();
      server.script['GET /leases/$leaseId'] = [
        LeasesApi.refusal('problem_forbidden', status: 403),
      ];
      await openRenewal(tester, server);
      expect(find.text('Réessayer'), findsOneWidget);
      await tapAndSettle(tester, find.text('Réessayer'));
      expect(find.text('Renouveler'), findsOneWidget);
    });

    testWidgets('320 px et texte à 200 % : aucun débordement', (tester) async {
      final server = EndApi();
      await openRenewal(
        tester,
        server,
        size: const Size(320, 900),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
