import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _title = 'Appartement · Résidence Roy';

Future<Harness> _open(
  WidgetTester tester, {
  String location = RouteName.tenantHome,
  FakeHandler handler = tenantApi,
  Size size = const Size(390, 2400),
  double textScale = 1,
}) => pumpApp(
  tester,
  handler: handler,
  location: location,
  size: size,
  textScale: textScale,
);

Future<void> _tap(WidgetTester tester, String text) async {
  final finder = find.text(text).first;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('188 · mes biens', () {
    testWidgets('bail du serveur : titre, adresse, dates et statut', (
      tester,
    ) async {
      await _open(tester);
      expect(find.text('Mes biens'), findsOneWidget);
      expect(find.text(_title), findsOneWidget);
      expect(find.text('12 rue du Port, 13002 Marseille'), findsOneWidget);
      expect(find.text('En cours'), findsOneWidget);
      expect(
        find.textContaining('Du 1 janv. 2026 au 31 déc. 2028'),
        findsOneWidget,
      );
    });

    testWidgets('recherche : sans résultat puis adresse trouvée', (
      tester,
    ) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField).first, 'introuvable');
      await tester.pumpAndSettle();
      expect(find.text(_title), findsNothing);

      await tester.enterText(find.byType(TextField).first, 'rue du port');
      await tester.pumpAndSettle();
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('échec du chargement : message puis reprise', (tester) async {
      var fail = true;
      await _open(
        tester,
        handler: (call) => call.path == '/tenant/leases' && fail
            ? networkFailure()
            : tenantApi(call),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      fail = false;
      await _tap(tester, 'Réessayer');
      expect(find.text(_title), findsOneWidget);
    });

    testWidgets('toucher un bail ouvre sa fiche', (tester) async {
      final app = await _open(tester);
      await _tap(tester, _title);
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantLease, ResourceArgs(tenantLeaseId)),
      );
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await _open(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });

  group('189 · détail d’un bien', () {
    Future<Harness> openDetail(
      WidgetTester tester, {
      FakeHandler handler = tenantApi,
      Size size = const Size(390, 2400),
      double textScale = 1,
    }) async {
      final app = await _open(
        tester,
        handler: handler,
        size: size,
        textScale: textScale,
      );
      await _tap(tester, _title);
      return app;
    }

    testWidgets('bail, finances, occupants et adresse du serveur', (
      tester,
    ) async {
      await openDetail(tester);
      expect(find.text('Détails du bien'), findsOneWidget);
      expect(find.text('Agence du Port · Bail BL-2026-76772'), findsOneWidget);
      expect(find.text('Informations du bail'), findsOneWidget);
      expect(find.text('36 mois · reconduction tacite'), findsOneWidget);
      expect(find.text('Mensuelle'), findsOneWidget);
      expect(find.text('Détails financiers'), findsOneWidget);
      expect(find.text('Loyer mensuel'), findsOneWidget);
      expect(find.text('Locataires et occupants'), findsOneWidget);
      expect(find.text('Camille Hernandez'), findsOneWidget);
      expect(find.text('Adresse'), findsOneWidget);
    });

    testWidgets('actions rapides : quittances, payer, signaler', (
      tester,
    ) async {
      final app = await openDetail(tester);
      await _tap(tester, 'Signaler');
      expect(app.router.current, const AppLocation(RouteName.tenantNewRequest));
    });

    testWidgets('« Payer » ouvre le paiement du bail', (tester) async {
      final app = await openDetail(tester);
      await _tap(tester, 'Payer');
      expect(
        app.router.current,
        const AppLocation(RouteName.tenantPayRent, ResourceArgs(tenantLeaseId)),
      );
    });

    testWidgets('échec du chargement : message puis reprise', (tester) async {
      var fail = true;
      await openDetail(
        tester,
        handler: (call) => call.path == '/tenant/leases/$tenantLeaseId' && fail
            ? networkFailure()
            : tenantApi(call),
      );
      expect(find.textContaining('Connexion impossible'), findsOneWidget);
      expect(find.text('Informations du bail'), findsNothing);
      fail = false;
      await _tap(tester, 'Réessayer');
      expect(find.text('Informations du bail'), findsOneWidget);
    });

    testWidgets('320 px et texte agrandi : aucun débordement', (tester) async {
      await openDetail(tester, size: const Size(320, 2400), textScale: 1.6);
      expect(tester.takeException(), isNull);
    });
  });
}
