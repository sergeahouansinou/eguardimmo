import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/core/routes/route_args.dart';
import 'package:eguardimmo/features/agency/stock/models/movement_kind.dart';
import 'package:eguardimmo/features/agency/stock/models/stock_args.dart';
import 'package:eguardimmo/features/agency/stock/widgets/stock_detail_parts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'stock_api.dart';
import 'stock_harness.dart';

Future<(Harness, StockApi)> _open(
  WidgetTester tester, {
  StockApi? server,
  String id = itemDraps,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openStock(
  tester,
  route: RouteName.agencyStockItem,
  arguments: ResourceArgs(id),
  server: server,
  size: size,
  textScale: textScale,
);

Future<void> _reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    300,
    scrollable: find.descendant(
      of: find.byType(RefreshIndicator),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Finder _action(String label) => find.descendant(
  of: find.byType(StockQuickAction),
  matching: find.text(label),
);

void main() {
  testWidgets('le détail montre niveau, informations, coûts et mouvements', (
    tester,
  ) async {
    final (_, _) = await _open(tester);
    expect(find.text('Détail article'), findsOneWidget);
    expect(find.text('Draps 140 × 200'), findsOneWidget);
    expect(find.text('ART-0001'), findsOneWidget);
    expect(find.text('Linge'), findsWidgets);
    expect(find.text('Actif'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('/ 40 pièce'), findsOneWidget);
    expect(find.text('Seuil min : 10'), findsOneWidget);
    expect(find.text('Dernier réappro : 9 nov. 2026'), findsOneWidget);
    expect(
      find.text(
        'Stock en dessous du seuil minimum (10). Réapprovisionnement recommandé.',
      ),
      findsOneWidget,
    );
    expect(find.text('Blanc Textile Pro'), findsOneWidget);
    expect(find.text('Buanderie, étagère 3'), findsOneWidget);
    await _reveal(tester, find.text('Notes : Laver à 60 °C'));
    expect(find.text('Notes : Laver à 60 °C'), findsOneWidget);
    expect(find.text('14,90\u00a0€'), findsOneWidget);
    expect(find.text('89,40\u00a0€'), findsOneWidget);
    await _reveal(tester, find.text('Résidence Les Palmiers'));
    expect(find.text('Résidence Les Palmiers'), findsOneWidget);
    await _reveal(tester, find.text('Remise en état du studio S-02'));
    expect(find.text('Derniers mouvements (2)'), findsOneWidget);
    expect(find.text('Remise en état du studio S-02'), findsOneWidget);
    expect(find.text('Commande Blanc Textile Pro'), findsOneWidget);
    expect(_action('Réappro.'), findsOneWidget);
    expect(_action('Sortie'), findsOneWidget);
    expect(_action('Ajuster'), findsOneWidget);
  });

  testWidgets('un article en stock suffisant n’affiche pas l’alerte', (
    tester,
  ) async {
    final server = StockApi()
      ..items = [itemJson(quantity: 30, minQuantity: 10)];
    final (_, _) = await _open(tester, server: server);
    expect(find.textContaining('Réapprovisionnement recommandé'), findsNothing);
    expect(find.text('30'), findsOneWidget);
  });

  testWidgets('un article introuvable propose de réessayer', (tester) async {
    final server = StockApi()
      ..script['GET /inventory/items/$itemDraps'] = [
        problem(404, 'inventory_item_not_found', 'Article introuvable.'),
      ];
    final (_, _) = await _open(tester, server: server);
    expect(find.text('Article introuvable.'), findsOneWidget);
    await _retry(tester);
    expect(find.text('Draps 140 × 200'), findsOneWidget);
  });

  testWidgets('un article inactif masque les actions de stock', (tester) async {
    final (_, _) = await _open(tester, id: itemCartouches);
    expect(find.text('Inactif'), findsOneWidget);
    expect(find.text('Réappro.'), findsNothing);
    await tester.tap(find.byTooltip('Actions sur l’article'));
    await tester.pumpAndSettle();
    expect(find.text('Activer'), findsOneWidget);
    expect(find.text('Désactiver'), findsNothing);
  });

  testWidgets('le comptable consulte sans menu ni actions', (tester) async {
    final server = StockApi()..roles = 'agency/roles_accountant';
    final (_, _) = await _open(tester, server: server);
    expect(find.text('Draps 140 × 200'), findsOneWidget);
    expect(find.byTooltip('Actions sur l’article'), findsNothing);
    expect(find.text('Réappro.'), findsNothing);
  });

  testWidgets('désactive l’article par PATCH puis recharge', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Actions sur l’article'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Désactiver'));
    await tester.pumpAndSettle();
    final write = writesOf(app).single;
    expect(write.method, 'PATCH');
    expect(write.path, '/org/$agencyOrgId/inventory/items/$itemDraps');
    expect(bodyOf(write), {'active': false});
    expect(find.text('Article désactivé'), findsOneWidget);
    final reads = app.api.calls.where(
      (call) =>
          call.method == 'GET' &&
          call.path == '/org/$agencyOrgId/inventory/items/$itemDraps',
    );
    expect(reads, hasLength(2));
  });

  testWidgets('un refus du serveur sur la désactivation est annoncé', (
    tester,
  ) async {
    final server = StockApi()
      ..script['PATCH /inventory/items/$itemDraps'] = [
        problem(403, 'forbidden', 'Action non autorisée.'),
      ];
    final (_, _) = await _open(tester, server: server);
    await tester.tap(find.byTooltip('Actions sur l’article'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Désactiver'));
    await tester.pumpAndSettle();
    expect(find.text('Action non autorisée.'), findsOneWidget);
  });

  testWidgets('Modifier ouvre le formulaire de l’article', (tester) async {
    final (app, _) = await _open(tester);
    await tester.tap(find.byTooltip('Actions sur l’article'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyStockItemForm);
    expect(
      app.router.current.arguments,
      isA<StockItemFormArgs>().having((a) => a.itemId, 'itemId', itemDraps),
    );
  });

  testWidgets('la propriété ouvre sa fiche', (tester) async {
    final (app, _) = await _open(tester);
    await _reveal(tester, find.text('Résidence Les Palmiers'));
    await tester.tap(find.text('Résidence Les Palmiers'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyProperty);
    expect(
      app.router.current.arguments,
      isA<ResourceArgs>().having((a) => a.id, 'id', propertyPins),
    );
  });

  for (final (label, kind) in [
    ('Réappro.', MovementKind.entry),
    ('Sortie', MovementKind.exit),
    ('Ajuster', MovementKind.adjust),
  ]) {
    testWidgets('« $label » ouvre le mouvement ${kind.key}', (tester) async {
      final (app, _) = await _open(tester);
      await _reveal(tester, _action(label));
      await tester.tap(_action(label));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyStockMovementForm);
      expect(
        app.router.current.arguments,
        isA<StockMovementArgs>()
            .having((a) => a.itemId, 'itemId', itemDraps)
            .having((a) => a.kind, 'kind', kind),
      );
    });
  }

  for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      final (_, _) = await _open(
        tester,
        size: Size(width, 812),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _retry(WidgetTester tester) async {
  await tester.tap(find.text('Réessayer'));
  await tester.pumpAndSettle();
}
