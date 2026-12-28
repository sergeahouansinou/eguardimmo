import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/stock/models/movement_kind.dart';
import 'package:eguardimmo/features/agency/stock/models/stock_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import 'stock_api.dart';
import 'stock_harness.dart';

void main() {
  testWidgets('la liste montre articles, niveaux et alerte de stock bas', (
    tester,
  ) async {
    final (app, _) = await openStock(tester);
    expect(find.text('Inventaire / Stock'), findsOneWidget);
    expect(find.text('Draps 140 × 200'), findsOneWidget);
    expect(find.text('Produit multi-surfaces 5 L'), findsOneWidget);
    expect(find.text('Cartouches d’encre HP 305'), findsOneWidget);
    expect(find.text('Stock bas'), findsNWidgets(2));
    expect(find.text('Inactif'), findsOneWidget);
    expect(find.text('/ 40 pièce'), findsOneWidget);
    expect(find.text('Blanc Textile Pro'), findsOneWidget);
    expect(find.text('Résidence Les Palmiers'), findsOneWidget);
    expect(find.text('Stock général'), findsNWidgets(2));
    expect(find.text('2 articles sous le seuil minimum'), findsOneWidget);
    final list = app.api.calls.firstWhere(
      (call) => call.path == '/org/$agencyOrgId/inventory/items',
    );
    expect(list.query, {'page': 1, 'per_page': 25});
  });

  testWidgets('la recherche relance la requête côté serveur', (tester) async {
    final (app, _) = await openStock(tester);
    await tester.enterText(find.byType(TextField), 'draps');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    final query = app.api.calls
        .lastWhere((call) => call.path.endsWith('/inventory/items'))
        .query;
    expect(query, {'search': 'draps', 'page': 1, 'per_page': 25});
    expect(find.text('Draps 140 × 200'), findsOneWidget);
    expect(find.text('Produit multi-surfaces 5 L'), findsNothing);
  });

  testWidgets('le filtre de catégorie montre les comptes et filtre', (
    tester,
  ) async {
    final (app, _) = await openStock(tester);
    await tester.tap(find.text('Toutes'));
    await tester.pumpAndSettle();
    expect(find.text('Stock bas'), findsWidgets);
    expect(find.text('Électronique'), findsOneWidget);
    await tester.tap(find.text('Linge').last);
    await tester.pumpAndSettle();
    final query = app.api.calls
        .lastWhere((call) => call.path.endsWith('/inventory/items'))
        .query;
    expect(query, {'category': 'linen', 'page': 1, 'per_page': 25});
    expect(find.text('Draps 140 × 200'), findsOneWidget);
    expect(find.text('Cartouches d’encre HP 305'), findsNothing);
  });

  testWidgets('« Voir » sur l’alerte filtre sur le stock bas', (tester) async {
    final (app, _) = await openStock(tester);
    await tester.tap(find.text('Voir'));
    await tester.pumpAndSettle();
    final query = app.api.calls
        .lastWhere((call) => call.path.endsWith('/inventory/items'))
        .query;
    expect(query, {'low': 1, 'page': 1, 'per_page': 25});
    expect(find.text('2 articles sous le seuil minimum'), findsNothing);
  });

  testWidgets('sans résultat, l’état vide invite à changer les filtres', (
    tester,
  ) async {
    final (_, _) = await openStock(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Aucun article trouvé'), findsOneWidget);
    expect(
      find.text('Modifiez votre recherche ou vos filtres.'),
      findsOneWidget,
    );
  });

  testWidgets('une erreur serveur se réessaie', (tester) async {
    final server = StockApi();
    server.script['GET /inventory/items'] = [
      problem(500, 'server_error', 'Erreur serveur.'),
    ];
    final (_, _) = await openStock(tester, server: server);
    expect(find.text('Réessayer'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('Draps 140 × 200'), findsOneWidget);
  });

  testWidgets('la suite se charge avec « Afficher plus »', (tester) async {
    final server = StockApi();
    server.script['GET /inventory/items'] = [
      pageJson(
        [
          for (var i = 0; i < 25; i++)
            itemJson(
              id: '0199f5d2-0001-7000-8000-0000000001${i.toString().padLeft(2, '0')}',
              name: 'Article $i',
            ),
        ],
        lastPage: 2,
        total: 26,
      ),
      pageJson(
        [
          itemJson(
            id: '0199f5d2-0001-7000-8000-000000000199',
            name: 'Article final',
          ),
        ],
        page: 2,
        lastPage: 2,
        total: 26,
      ),
    ];
    final (app, _) = await openStock(tester, server: server);
    await tester.drag(find.byType(ListView).last, const Offset(0, -4000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Afficher plus'));
    await tester.pumpAndSettle();
    final query = app.api.calls
        .lastWhere((call) => call.path.endsWith('/inventory/items'))
        .query;
    expect(query!['page'], 2);
    expect(find.text('Article final'), findsOneWidget);
    expect(find.text('Afficher plus'), findsNothing);
  });

  testWidgets('l’onglet Mouvements liste le journal et filtre par type', (
    tester,
  ) async {
    final (app, _) = await openStock(tester);
    await tester.tap(find.text('Mouvements'));
    await tester.pumpAndSettle();
    expect(find.text('Remise en état du studio S-02'), findsOneWidget);
    expect(find.text('−8'), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
    expect(find.text('Koffi Adjovi'), findsNWidgets(2));
    expect(find.text('21 nov. 2026'), findsOneWidget);
    await tester.tap(find.text('Tous'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entrées').last);
    await tester.pumpAndSettle();
    final query = app.api.calls
        .lastWhere((call) => call.path.endsWith('/inventory/movements'))
        .query;
    expect(query, {'kind': 'in', 'page': 1, 'per_page': 25});
    expect(find.text('Remise en état du studio S-02'), findsNothing);
    expect(find.text('Commande Blanc Textile Pro'), findsOneWidget);
  });

  testWidgets('l’onglet Stats montre indicateurs, catégories et consommation', (
    tester,
  ) async {
    final (_, _) = await openStock(tester);
    await tester.tap(find.text('Stats'));
    await tester.pumpAndSettle();
    expect(find.text('Total articles'), findsOneWidget);
    expect(find.text('113,40\u00a0€'), findsOneWidget);
    expect(find.text('Par catégorie'), findsOneWidget);
    expect(find.text('Nettoyage'), findsOneWidget);
    expect(find.text('Top consommés'), findsOneWidget);
    expect(find.text('−12'), findsOneWidget);
    expect(find.text('Articles en stock bas'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.byTooltip('Ajouter'), findsNothing);
  });

  testWidgets('une ligne ouvre la fiche de l’article', (tester) async {
    final (app, _) = await openStock(tester);
    await tester.tap(find.text('Draps 140 × 200'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyStockItem);
  });

  testWidgets('le bouton + propose article, entrée, sortie et ajustement', (
    tester,
  ) async {
    final (_, _) = await openStock(tester);
    await tester.tap(find.byTooltip('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('Nouvel article'), findsOneWidget);
    expect(find.text('Nouvelle entrée'), findsOneWidget);
    expect(find.text('Nouvelle sortie'), findsOneWidget);
    expect(find.text('Ajustement'), findsOneWidget);
  });

  testWidgets('« Nouvel article » ouvre le formulaire de création', (
    tester,
  ) async {
    final (app, _) = await openStock(tester);
    await tester.tap(find.byTooltip('Ajouter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nouvel article'));
    await tester.pumpAndSettle();
    expect(app.router.current.name, RouteName.agencyStockItemForm);
    expect(
      app.router.current.arguments,
      isA<StockItemFormArgs>().having((a) => a.itemId, 'itemId', isNull),
    );
  });

  for (final (label, kind) in [
    ('Nouvelle entrée', MovementKind.entry),
    ('Nouvelle sortie', MovementKind.exit),
    ('Ajustement', MovementKind.adjust),
  ]) {
    testWidgets('« $label » ouvre le mouvement ${kind.key}', (tester) async {
      final (app, _) = await openStock(tester);
      await tester.tap(find.byTooltip('Ajouter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(app.router.current.name, RouteName.agencyStockMovementForm);
      expect(
        app.router.current.arguments,
        isA<StockMovementArgs>()
            .having((a) => a.kind, 'kind', kind)
            .having((a) => a.itemId, 'itemId', isNull),
      );
    });
  }

  testWidgets('le comptable consulte sans pouvoir ajouter', (tester) async {
    final server = StockApi()..roles = 'agency/roles_accountant';
    final (_, _) = await openStock(tester, server: server);
    expect(find.text('Draps 140 × 200'), findsOneWidget);
    expect(find.byTooltip('Ajouter'), findsNothing);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      final (_, _) = await openStock(
        tester,
        size: Size(width, 844),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      for (final tab in ['Mouvements', 'Stats']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
}
