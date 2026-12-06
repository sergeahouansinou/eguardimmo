import 'package:eguardimmo/core/routes/app_location.dart';
import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/core/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/harness.dart';
import '../../helpers/tenant_api.dart';

const _title = 'Appartement · Résidence Roy';

Future<Harness> _openLeases(
  WidgetTester tester, {
  FakeHandler handler = tenantApi,
  Size size = const Size(390, 1800),
  double textScale = 1,
}) async {
  final app = await pumpApp(
    tester,
    handler: handler,
    location: RouteName.tenantHome,
    size: size,
    textScale: textScale,
  );
  final entry = find.text('Mes biens');
  await tester.scrollUntilVisible(
    entry,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(entry);
  await tester.pumpAndSettle();
  await tester.tap(entry);
  await tester.pumpAndSettle();
  return app;
}

Future<void> _tapChip(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> _openDetail(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text(_title),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.text(_title));
  await tester.pumpAndSettle();
  await tester.tap(find.text(_title));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mes biens : liste, filtre par statut et recherche', (
    tester,
  ) async {
    final app = await _openLeases(tester);
    expect(app.router.current, const AppLocation(RouteName.tenantLeases));
    expect(find.text(_title), findsOneWidget);
    expect(find.text('En cours'), findsWidgets);
    expect(find.text('BL-2026-76772'), findsOneWidget);
    expect(find.textContaining('· Agence du Port'), findsOneWidget);
    expect(
      find.textContaining('Appartement · 42,5 m² · étage 2'),
      findsOneWidget,
    );

    await _tapChip(tester, 'Terminé');
    expect(find.text(_title), findsNothing);
    expect(
      find.text('Aucun bien ne correspond à votre recherche.'),
      findsOneWidget,
    );

    await _tapChip(tester, 'Tous');
    await tester.enterText(find.byType(TextFormField), 'introuvable');
    await tester.pumpAndSettle();
    expect(find.text(_title), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'rue du port');
    await tester.pumpAndSettle();
    expect(find.text(_title), findsOneWidget);
  });

  testWidgets('détail du bien : bail, finances et occupants du serveur', (
    tester,
  ) async {
    final app = await _openLeases(tester);
    await _openDetail(tester);
    expect(
      app.router.current,
      const AppLocation(RouteName.tenantLease, ResourceArgs(tenantLeaseId)),
    );
    expect(
      find.textContaining('Agence du Port · Bail BL-2026-76772'),
      findsOneWidget,
    );
    expect(find.text('36 mois'), findsOneWidget);
    expect(find.text('Mensuelle'), findsOneWidget);
    expect(find.text('le 5 de la période'), findsOneWidget);

    await _tapChip(tester, 'Finances');
    expect(find.text('Loyer (indexé)'), findsOneWidget);
    expect(
      find.text(Formatters.money(65000, currency: 'EUR')),
      findsNWidgets(2),
    );

    await _tapChip(tester, 'Occupants');
    expect(find.text('Camille Hernandez (vous)'), findsOneWidget);

    await _tapChip(tester, 'Échéances');
    expect(find.text('Aucune échéance appelée pour ce bail.'), findsOneWidget);
    expect(find.text('Mode de paiement'), findsNothing);
  });

  testWidgets('détail du bien : échec visible puis reprise', (tester) async {
    var fail = true;
    await _openLeases(
      tester,
      handler: (call) {
        if (call.path == '/tenant/leases/$tenantLeaseId' && fail) {
          return networkFailure();
        }
        return tenantApi(call);
      },
    );
    await _openDetail(tester);
    expect(find.textContaining('Connexion impossible'), findsOneWidget);
    expect(find.text('Informations du bail'), findsNothing);

    fail = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Informations du bail'), findsOneWidget);
  });

  testWidgets('biens à 320 px et texte agrandi : aucun débordement', (
    tester,
  ) async {
    await _openLeases(tester, size: const Size(320, 640), textScale: 1.6);
    expect(tester.takeException(), isNull);
    await _openDetail(tester);
    expect(tester.takeException(), isNull);
  });
}
