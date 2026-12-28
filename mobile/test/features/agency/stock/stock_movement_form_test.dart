import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/stock/models/movement_kind.dart';
import 'package:eguardimmo/features/agency/stock/models/stock_args.dart';
import 'package:eguardimmo/features/agency/stock/widgets/stock_kind_select.dart';
import 'package:eguardimmo/features/agency/stock/widgets/stock_select_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'stock_api.dart';
import 'stock_harness.dart';

const _create = 'POST /inventory/movements';
const _roy = '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee';

Future<(Harness, StockApi)> _open(
  WidgetTester tester, {
  StockApi? server,
  StockMovementArgs args = const StockMovementArgs(
    itemId: itemDraps,
    kind: MovementKind.entry,
  ),
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openStock(
  tester,
  route: RouteName.agencyStockMovementForm,
  arguments: args,
  server: server,
  size: size,
  textScale: textScale,
);

Finder _input(String hint) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.hintText == hint,
);

Future<void> _type(WidgetTester tester, String hint, String text) async {
  await tester.ensureVisible(_input(hint));
  await tester.enterText(_input(hint), text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).hitTestable();
  await tester.ensureVisible(target.first);
  await tester.tap(target.first);
  await tester.pumpAndSettle();
}

Future<void> _kind(WidgetTester tester, String label) async {
  final select = find.byType(StockKindSelect);
  await tester.ensureVisible(select);
  await tester.tap(
    find.descendant(of: select, matching: find.byType(StockSelectRow)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('enregistre une entrée et annonce le stock attendu', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    expect(find.text('Nouveau mouvement'), findsOneWidget);
    expect(find.text('Draps 140 × 200 (6 pièce)'), findsOneWidget);
    expect(find.text('Stock actuel :'), findsOneWidget);
    expect(find.text('/ 40 pièce'), findsOneWidget);
    expect(find.text('champ requis'), findsOneWidget);
    await _type(tester, 'Quantité…', '10');
    expect(find.text('16'), findsOneWidget);
    expect(find.text('champ requis'), findsNothing);
    await _tap(tester, 'Enregistrer le mouvement');
    final writes = writesOf(app);
    expect(writes, hasLength(1));
    expect(writes.single.path, '/org/$agencyOrgId/inventory/movements');
    expect(bodyOf(writes.single), {
      'item_id': itemDraps,
      'kind': 'in',
      'quantity': 10,
      'property_id': null,
      'reason': null,
      'notes': null,
    });
    expect(writes.single.headers?['Idempotency-Key'], isNotEmpty);
    expect(find.text('Mouvement enregistré avec succès'), findsOneWidget);
    expect(find.text('Nouveau mouvement'), findsNothing);
  });

  testWidgets('une sortie supérieure au stock est refusée avant l’envoi', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      args: const StockMovementArgs(itemId: itemDraps, kind: MovementKind.exit),
    );
    await _type(tester, 'Quantité…', '7');
    expect(find.text('-1'), findsNothing);
    await _tap(tester, 'Enregistrer le mouvement');
    expect(find.text('Stock insuffisant'), findsOneWidget);
    expect(writesOf(app), isEmpty);
    await _type(tester, 'Quantité…', '6');
    expect(find.text('0'), findsWidgets);
    await _tap(tester, 'Enregistrer le mouvement');
    final body = bodyOf(writesOf(app).single);
    expect(body['kind'], 'out');
    expect(body['quantity'], 6);
  });

  testWidgets('un ajustement fixe le stock absolu, zéro compris', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _kind(tester, 'Ajustement');
    expect(
      find.textContaining(
        'Nouveau stock (quantité absolue)',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(find.text('Ajuster le stock'), findsOneWidget);
    await _type(tester, 'Nouveau stock…', '0');
    await _tap(tester, 'Ajuster le stock');
    final body = bodyOf(writesOf(app).single);
    expect(body['kind'], 'adjust');
    expect(body['quantity'], 0);
    expect(find.text('Stock ajusté avec succès'), findsOneWidget);
  });

  for (final (label, key) in [
    ('Transfert', 'transfer'),
    ('Perte', 'loss'),
    ('Retour', 'return'),
  ]) {
    testWidgets('le type « $label » envoie la clé $key', (tester) async {
      final (app, _) = await _open(tester);
      await _kind(tester, label);
      await _type(tester, 'Quantité…', '1');
      await _tap(tester, 'Enregistrer le mouvement');
      expect(bodyOf(writesOf(app).single)['kind'], key);
    });
  }

  testWidgets('sans article ni quantité, les deux champs sont signalés', (
    tester,
  ) async {
    final (app, _) = await _open(tester, args: const StockMovementArgs());
    expect(find.text('2'), findsOneWidget);
    expect(find.text('champs requis'), findsOneWidget);
    await _tap(tester, 'Enregistrer le mouvement');
    expect(find.text('Article requis'), findsOneWidget);
    expect(find.text('Quantité requise'), findsOneWidget);
    expect(writesOf(app), isEmpty);
  });

  testWidgets('choisit l’article dans la liste des articles actifs', (
    tester,
  ) async {
    final (app, _) = await _open(tester, args: const StockMovementArgs());
    await _tap(tester, 'Sélectionner un article');
    final call = app.api.calls.lastWhere(
      (c) => c.path.endsWith('/inventory/items'),
    );
    expect(call.query?['active'], 1);
    await _tap(tester, 'Produit multi-surfaces 5 L (2 bidon)');
    expect(find.text('Stock actuel :'), findsOneWidget);
    expect(find.text('/ 12 bidon'), findsOneWidget);
    await _type(tester, 'Quantité…', 'abc');
    await _tap(tester, 'Enregistrer le mouvement');
    expect(find.text('Quantité invalide'), findsOneWidget);
    await _type(tester, 'Quantité…', '3');
    await _tap(tester, 'Enregistrer le mouvement');
    expect(bodyOf(writesOf(app).single)['item_id'], itemBidon);
  });

  testWidgets('envoie propriété, raison et notes', (tester) async {
    final (app, _) = await _open(tester);
    await _tap(tester, 'Aucune');
    expect(find.text('Résidence Roy'), findsOneWidget);
    await _tap(tester, 'Résidence Roy');
    await _tap(tester, 'Ajouter des détails · 2 champs facultatifs');
    await _type(tester, 'Raison du mouvement…', ' Commande fournisseur ');
    await _type(tester, 'Notes (optionnel)…', 'Livraison du matin');
    await _type(tester, 'Quantité…', '4');
    await _tap(tester, 'Enregistrer le mouvement');
    expect(bodyOf(writesOf(app).single), {
      'item_id': itemDraps,
      'kind': 'in',
      'quantity': 4,
      'property_id': _roy,
      'reason': 'Commande fournisseur',
      'notes': 'Livraison du matin',
    });
  });

  testWidgets('« Jusqu’au maximum » calcule la quantité puis s’annule', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      args: const StockMovementArgs(itemId: itemDraps, kind: MovementKind.exit),
    );
    await _tap(tester, 'Jusqu’au maximum');
    expect(
      tester.widget<TextField>(_input('Quantité…')).controller!.text,
      '34',
    );
    expect(find.text('Quantité pour revenir au maximum.'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    await _tap(tester, 'Annuler');
    expect(tester.widget<TextField>(_input('Quantité…')).controller!.text, '');
    expect(find.text('Quantité pour revenir au maximum.'), findsNothing);
    await _tap(tester, 'Jusqu’au maximum');
    await _tap(tester, 'Enregistrer le mouvement');
    final body = bodyOf(writesOf(app).single);
    expect(body['kind'], 'in');
    expect(body['quantity'], 34);
  });

  testWidgets('le stock insuffisant du serveur s’affiche sous la quantité', (
    tester,
  ) async {
    final server = StockApi()
      ..script[_create] = [
        problem(
          422,
          'insufficient_stock',
          'Stock insuffisant pour cette sortie.',
        ),
      ];
    final (app, _) = await _open(
      tester,
      server: server,
      args: const StockMovementArgs(itemId: itemDraps, kind: MovementKind.exit),
    );
    await _type(tester, 'Quantité…', '2');
    await _tap(tester, 'Enregistrer le mouvement');
    expect(find.text('Stock insuffisant pour cette sortie.'), findsOneWidget);
    expect(find.text('Nouveau mouvement'), findsOneWidget);
    expect(writesOf(app), hasLength(1));
  });

  testWidgets('un article inactif côté serveur est annoncé en tête', (
    tester,
  ) async {
    final server = StockApi()
      ..script[_create] = [
        problem(409, 'inventory_item_inactive', 'Cet article est désactivé.'),
      ];
    final (_, _) = await _open(tester, server: server);
    await _type(tester, 'Quantité…', '2');
    await _tap(tester, 'Enregistrer le mouvement');
    expect(find.text('Cet article est désactivé.'), findsOneWidget);
    expect(find.text('Nouveau mouvement'), findsOneWidget);
  });

  testWidgets('un article introuvable propose de réessayer', (tester) async {
    final server = StockApi()
      ..script['GET /inventory/items/$itemDraps'] = [
        problem(404, 'inventory_item_not_found', 'Article introuvable.'),
      ];
    final (_, _) = await _open(tester, server: server);
    expect(find.text('Article introuvable.'), findsOneWidget);
    await _tap(tester, 'Réessayer');
    expect(find.text('Draps 140 × 200 (6 pièce)'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(tester, size: Size(width, 812), textScale: scale);
      expect(tester.takeException(), isNull);
      await _type(tester, 'Quantité…', '10');
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
