import 'package:eguardimmo/core/routes/app_routes.dart';
import 'package:eguardimmo/features/agency/stock/models/stock_args.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/agency_api.dart';
import '../../../helpers/fakes.dart';
import '../../../helpers/harness.dart';
import 'stock_api.dart';
import 'stock_harness.dart';

const _create = 'POST /inventory/items';
const _roy = '01a1ef81-4fa7-73e7-83f2-ee41e69f4bee';

Future<(Harness, StockApi)> _open(
  WidgetTester tester, {
  StockApi? server,
  StockItemFormArgs args = const StockItemFormArgs(),
  Size size = const Size(390, 844),
  double textScale = 1,
}) => openStock(
  tester,
  route: RouteName.agencyStockItemForm,
  arguments: args,
  server: server,
  size: size,
  textScale: textScale,
);

Finder _input(String hint, {int at = 0}) => find
    .byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.hintText == hint,
    )
    .at(at);

Future<void> _type(
  WidgetTester tester,
  String hint,
  String text, {
  int at = 0,
}) async {
  await tester.ensureVisible(_input(hint, at: at));
  await tester.enterText(_input(hint, at: at), text);
  await tester.pump();
}

String _text(WidgetTester tester, String hint, {int at = 0}) =>
    tester.widget<TextField>(_input(hint, at: at)).controller!.text;

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).hitTestable();
  await tester.ensureVisible(target.first);
  await tester.tap(target.first);
  await tester.pumpAndSettle();
}

Future<void> _details(WidgetTester tester) =>
    _tap(tester, 'Ajouter des détails · 6 champs facultatifs');

void main() {
  testWidgets('crée un article avec les valeurs par défaut', (tester) async {
    final (app, _) = await _open(tester);
    expect(find.text('Nouvel article'), findsOneWidget);
    expect(find.text('champ requis'), findsOneWidget);
    await _type(tester, 'Nom de l’article…', '  Savon liquide 5 L ');
    expect(find.text('champ requis'), findsNothing);
    await _tap(tester, 'Créer l’article');
    final writes = writesOf(app);
    expect(writes, hasLength(1));
    expect(writes.single.method, 'POST');
    expect(writes.single.path, '/org/$agencyOrgId/inventory/items');
    expect(bodyOf(writes.single), {
      'name': 'Savon liquide 5 L',
      'category': 'cleaning',
      'unit': 'pièce',
      'min_quantity': 0,
      'max_quantity': null,
      'unit_cost_minor': 0,
      'supplier_id': null,
      'property_id': null,
      'location': null,
      'notes': null,
    });
    expect(writes.single.headers?['Idempotency-Key'], isNotEmpty);
    expect(find.text('Article créé avec succès'), findsOneWidget);
    expect(find.text('Nouvel article'), findsNothing);
  });

  testWidgets(
    'envoie catégorie, unité, propriété, seuils, coût et logistique',
    (tester) async {
      final (app, _) = await _open(tester);
      await _type(tester, 'Nom de l’article…', 'Draps 160');
      await _tap(tester, 'Nettoyage');
      await _tap(tester, 'Linge');
      await _tap(tester, 'pièce');
      await _tap(tester, 'litre');
      await _tap(tester, 'Aucune (stock général)');
      await _tap(tester, 'Résidence Roy');
      await _details(tester);
      await _type(tester, '0', '5', at: 0);
      await _type(tester, '0', '20', at: 1);
      await _type(tester, '0,00', '14,90');
      await _tap(tester, 'Choisir un fournisseur');
      await _tap(tester, 'Blanc Textile Pro');
      await _type(tester, 'Ex : Entrepôt A, étagère 3…', ' Buanderie ');
      await _type(tester, 'Notes internes (optionnel)…', 'Laver à 60 °C');
      await _tap(tester, 'Créer l’article');
      expect(bodyOf(writesOf(app).single), {
        'name': 'Draps 160',
        'category': 'linen',
        'unit': 'litre',
        'min_quantity': 5,
        'max_quantity': 20,
        'unit_cost_minor': 1490,
        'supplier_id': supplierTextile,
        'property_id': _roy,
        'location': 'Buanderie',
        'notes': 'Laver à 60 °C',
      });
    },
  );

  testWidgets('refuse un nom vide sans rien envoyer', (tester) async {
    final (app, _) = await _open(tester);
    await _tap(tester, 'Créer l’article');
    expect(find.text('Ce champ est requis'), findsOneWidget);
    expect(writesOf(app), isEmpty);
    await _type(tester, 'Nom de l’article…', 'Gants');
    expect(find.text('Ce champ est requis'), findsNothing);
  });

  testWidgets('contrôle seuils et coût avant l’envoi', (tester) async {
    final (app, _) = await _open(tester);
    await _type(tester, 'Nom de l’article…', 'Gants');
    await _details(tester);
    await _type(tester, '0', '50', at: 0);
    await _type(tester, '0', '40', at: 1);
    await _type(tester, '0,00', '1,999');
    await _tap(tester, 'Créer l’article');
    expect(find.text('Le seuil minimum dépasse le stock maximum'), findsOne);
    expect(find.text('Coût invalide : deux décimales au plus'), findsOne);
    await _type(tester, '0', 'abc', at: 0);
    expect(find.text('Les seuils sont des nombres entiers'), findsOne);
    expect(writesOf(app), isEmpty);
    await _type(tester, '0', '10', at: 0);
    await _type(tester, '0,00', '2,5');
    await _tap(tester, 'Créer l’article');
    expect(bodyOf(writesOf(app).single)['unit_cost_minor'], 250);
  });

  testWidgets('affiche l’erreur de champ renvoyée par le serveur', (
    tester,
  ) async {
    final server = StockApi()
      ..script[_create] = [
        problem(
          422,
          'validation_failed',
          'Données invalides.',
          fieldErrors: {
            'name': ['Un article porte déjà ce nom.'],
          },
        ),
      ];
    final (app, _) = await _open(tester, server: server);
    await _type(tester, 'Nom de l’article…', 'Draps 140 × 200');
    await _tap(tester, 'Créer l’article');
    expect(find.text('Un article porte déjà ce nom.'), findsOneWidget);
    expect(find.text('Nouvel article'), findsOneWidget);
    expect(writesOf(app), hasLength(1));
  });

  testWidgets('place l’incohérence de seuils du serveur sous les seuils', (
    tester,
  ) async {
    final server = StockApi()
      ..script[_create] = [
        problem(
          422,
          'inventory_range_invalid',
          'Le seuil minimum dépasse le stock maximum.',
        ),
      ];
    final (_, _) = await _open(tester, server: server);
    await _type(tester, 'Nom de l’article…', 'Gants');
    await _details(tester);
    await _type(tester, '0', '1', at: 0);
    await _type(tester, '0', '5', at: 1);
    await _tap(tester, 'Créer l’article');
    expect(
      find.text('Le seuil minimum dépasse le stock maximum.'),
      findsOneWidget,
    );
  });

  testWidgets('montre une panne serveur sans fermer le formulaire', (
    tester,
  ) async {
    final server = StockApi()
      ..script[_create] = [problem(500, 'server_error', 'Erreur serveur.')];
    final (_, _) = await _open(tester, server: server);
    await _type(tester, 'Nom de l’article…', 'Gants');
    await _tap(tester, 'Créer l’article');
    expect(find.text('Erreur serveur.'), findsOneWidget);
    expect(find.text('Nouvel article'), findsOneWidget);
  });

  testWidgets('la recherche de fournisseur interroge les contacts', (
    tester,
  ) async {
    final (app, _) = await _open(tester);
    await _details(tester);
    await _tap(tester, 'Choisir un fournisseur');
    expect(find.text('Aucun fournisseur'), findsOneWidget);
    expect(find.text('commandes@blanc-textile.example'), findsOneWidget);
    final call = app.api.calls.lastWhere((c) => c.path.endsWith('/parties'));
    expect(call.query?['status'], 'active');
  });

  testWidgets('dupliquer préremplit puis annule', (tester) async {
    final (app, _) = await _open(tester);
    await _tap(tester, 'Dupliquer');
    await _tap(tester, 'Draps 140 × 200');
    expect(_text(tester, 'Nom de l’article…'), 'Draps 140 × 200 (copie)');
    expect(find.text('Copie de « Draps 140 × 200 ».'), findsOneWidget);
    expect(_text(tester, '0', at: 0), '10');
    expect(_text(tester, '0', at: 1), '40');
    expect(_text(tester, '0,00'), '14,90');
    expect(find.text('Blanc Textile Pro'), findsOneWidget);
    await _tap(tester, 'Annuler');
    expect(_text(tester, 'Nom de l’article…'), '');
    expect(find.text('Copie de « Draps 140 × 200 ».'), findsNothing);
    expect(find.text('Choisir un fournisseur'), findsNothing);
    expect(writesOf(app), isEmpty);
  });

  testWidgets('modifie un article existant par PATCH', (tester) async {
    final (app, _) = await _open(
      tester,
      args: const StockItemFormArgs(itemId: itemDraps),
    );
    expect(find.text('Modifier l’article'), findsOneWidget);
    expect(find.text('Dupliquer'), findsNothing);
    expect(_text(tester, 'Nom de l’article…'), 'Draps 140 × 200');
    expect(_text(tester, '0', at: 0), '10');
    expect(_text(tester, '0', at: 1), '40');
    expect(_text(tester, '0,00'), '14,90');
    expect(find.text('Blanc Textile Pro'), findsOneWidget);
    expect(find.text('Résidence Les Palmiers'), findsOneWidget);
    await _type(tester, 'Nom de l’article…', 'Draps 160 × 200');
    await _tap(tester, 'Enregistrer');
    final write = writesOf(app).single;
    expect(write.method, 'PATCH');
    expect(write.path, '/org/$agencyOrgId/inventory/items/$itemDraps');
    expect(bodyOf(write), {
      'name': 'Draps 160 × 200',
      'category': 'linen',
      'unit': 'pièce',
      'min_quantity': 10,
      'max_quantity': 40,
      'unit_cost_minor': 1490,
      'supplier_id': supplierTextile,
      'property_id': propertyPins,
      'location': 'Buanderie, étagère 3',
      'notes': 'Laver à 60 °C',
    });
    expect(find.text('Article enregistré'), findsOneWidget);
  });

  testWidgets('retire propriété et fournisseur en modification', (
    tester,
  ) async {
    final (app, _) = await _open(
      tester,
      args: const StockItemFormArgs(itemId: itemDraps),
    );
    await _tap(tester, 'Résidence Les Palmiers');
    await _tap(tester, 'Aucune (stock général)');
    await _tap(tester, 'Blanc Textile Pro');
    await _tap(tester, 'Aucun fournisseur');
    await _tap(tester, 'Enregistrer');
    final body = bodyOf(writesOf(app).single);
    expect(body['property_id'], isNull);
    expect(body['supplier_id'], isNull);
    expect(body.containsKey('property_id'), isTrue);
  });

  testWidgets('un article introuvable affiche l’erreur', (tester) async {
    final server = StockApi()
      ..script['GET /inventory/items/$itemDraps'] = [
        problem(404, 'inventory_item_not_found', 'Article introuvable.'),
      ];
    final (_, _) = await _open(
      tester,
      server: server,
      args: const StockItemFormArgs(itemId: itemDraps),
    );
    expect(find.text('Article introuvable.'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });

  for (final (width, scale) in [(375.0, 1.0), (320.0, 2.0)]) {
    testWidgets('aucun débordement à $width px, texte ×$scale', (tester) async {
      await _open(
        tester,
        args: const StockItemFormArgs(itemId: itemDraps),
        size: Size(width, 812),
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await _type(
        tester,
        'Nom de l’article…',
        'Un nom d’article très long pour tester la troncature des champs',
      );
      expect(tester.takeException(), isNull);
    });
  }
}
