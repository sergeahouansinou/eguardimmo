import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/routes/router_manager.dart';
import 'package:eguardimmo/features/agency/compliance/models/compliance_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/harness.dart';
import 'support/compliance_api.dart';
import 'support/compliance_harness.dart' show tapText;

Future<(Harness, ComplianceApi)> openRoute(
  WidgetTester tester,
  String route, {
  Object? arguments,
  Size size = const Size(390, 1800),
}) async {
  final server = ComplianceApi();
  final app = await pumpApp(
    tester,
    handler: server.call,
    size: size,
    profiles: [Fixtures.organizationProfile(kind: 'agency')],
  );
  await tester.tap(profileButton('Voyageur'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Agence Rhône Immo'));
  await tester.pumpAndSettle();
  RouterManager.go(app.router.navigator!, route, arguments: arguments);
  await tester.pumpAndSettle();
  return (app, server);
}

void main() {
  group('Routes de conformité (garde de profil et providers réels)', () {
    testWidgets('le tableau de conformité s’ouvre dans l’espace agence', (
      tester,
    ) async {
      final (_, server) = await openRoute(tester, RouteName.agencyCompliance);
      expect(find.text('Conformité'), findsOneWidget);
      expect(find.text('Obligations de l’agence'), findsOneWidget);
      expect(
        server.reads.any(
          (c) => c.path.endsWith('/documents/certificates/summary'),
        ),
        isTrue,
      );
    });

    testWidgets('la fiche d’une pièce s’ouvre avec son identifiant', (
      tester,
    ) async {
      await openRoute(
        tester,
        RouteName.agencyCertificate,
        arguments: ResourceArgs(dpeCertificateId),
      );
      expect(find.text('Historique (2)'), findsOneWidget);
    });

    testWidgets('sans argument valide, la fiche est refusée', (tester) async {
      await openRoute(tester, RouteName.agencyCertificate);
      expect(find.text('Historique (2)'), findsNothing);
      expect(find.text('Conformité'), findsNothing);
    });

    testWidgets(
      'la création s’ouvre sans argument, préremplie ou en renouvellement',
      (tester) async {
        await openRoute(tester, RouteName.agencyCertificateNew);
        expect(find.text('Nouvelle pièce'), findsOneWidget);
      },
    );

    testWidgets('le renouvellement s’ouvre avec l’identifiant de la pièce', (
      tester,
    ) async {
      await openRoute(
        tester,
        RouteName.agencyCertificateNew,
        arguments: ResourceArgs(dpeCertificateId),
      );
      expect(find.text('Renouveler la pièce'), findsOneWidget);
    });

    testWidgets('une création préremplie reprend type et objet', (
      tester,
    ) async {
      await openRoute(
        tester,
        RouteName.agencyCertificateNew,
        arguments: NewCertificateArgs(typeId: guaranteeTypeId),
      );
      expect(find.text('Garantie financière'), findsOneWidget);
      expect(find.text('Montant garanti'), findsOneWidget);
    });

    testWidgets('des arguments d’un autre type sont refusés', (tester) async {
      await openRoute(tester, RouteName.agencyCertificateNew, arguments: 'x');
      expect(find.text('Nouvelle pièce'), findsNothing);
      expect(find.text('Renouveler la pièce'), findsNothing);
    });

    testWidgets('la fiche se lit à 320 px dans l’application complète', (
      tester,
    ) async {
      await openRoute(
        tester,
        RouteName.agencyCompliance,
        size: const Size(320, 1800),
      );
      await tapText(tester, 'Pièces (4)');
      expect(tester.takeException(), isNull);
    });
  });
}
