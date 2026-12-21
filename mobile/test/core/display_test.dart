import 'package:eguardimmo/core/display/display_sheet.dart';
import 'package:eguardimmo/core/display/list_display_controller.dart';
import 'package:eguardimmo/core/display/list_display_options.dart';
import 'package:eguardimmo/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class const _Row(final String name, final int amount, final String kind) {}

final _spec = ListDisplaySpec<_Row>(
  screenId: 'test.lignes',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => a.name.compareTo(b.name),
    ),
    SortOption(
      id: 'montant',
      label: 'Montant',
      compare: (a, b) => a.amount.compareTo(b.amount),
    ),
  ],
  filters: [
    FilterOption(
      id: 'kind',
      label: 'Nature',
      choices: const [
        FilterChoice(value: 'a', label: 'Loyer'),
        FilterChoice(value: 'b', label: 'Facture'),
      ],
      matches: (row, value) => row.kind == value,
    ),
  ],
  searchText: (row) => [row.name],
);

const _rows = [
  _Row('Élodie Brun', 300, 'a'),
  _Row('Zoé Martin', 100, 'b'),
  _Row('Adam Durand', 200, 'a'),
  _Row('Adèle Roy', 200, 'b'),
];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ListDisplaySpec.apply', () {
    test('tri croissant puis décroissant, stable à égalité', () {
      final asc = _spec.defaults.copyWith(sortId: 'montant');
      expect(_spec.apply(_rows, asc).map((r) => r.name), [
        'Zoé Martin',
        'Adam Durand',
        'Adèle Roy',
        'Élodie Brun',
      ]);
      final desc = asc.copyWith(ascending: false);
      expect(_spec.apply(_rows, desc).map((r) => r.name), [
        'Élodie Brun',
        'Adam Durand',
        'Adèle Roy',
        'Zoé Martin',
      ]);
    });

    test('recherche sans accent ni casse, tous les mots', () {
      List<String> found(String q) => _spec
          .apply(_rows, _spec.defaults.copyWith(query: q))
          .map((r) => r.name)
          .toList();
      expect(found('elodie'), ['Élodie Brun']);
      expect(found('ADE'), ['Adèle Roy']);
      expect(found('zoe mar'), ['Zoé Martin']);
      expect(found('inconnu'), isEmpty);
    });

    test('filtre et recherche se cumulent', () {
      final options = _spec.defaults.copyWith(
        filters: {'kind': 'a'},
        query: 'ad',
      );
      expect(_spec.apply(_rows, options).map((r) => r.name), ['Adam Durand']);
    });

    test('réglages modifiés comptés', () {
      expect(_spec.activeCount(_spec.defaults), 0);
      expect(
        _spec.activeCount(
          _spec.defaults.copyWith(
            mode: DisplayMode.compact,
            ascending: false,
            filters: {'kind': 'a'},
          ),
        ),
        3,
      );
    });
  });

  group('ListDisplayController', () {
    test('conserve mode, tri et filtres, jamais la recherche', () async {
      final first = ListDisplayController<_Row>(_spec);
      await first.load();
      first
        ..setMode(DisplayMode.cards)
        ..setSort('montant')
        ..toggleOrder()
        ..setFilter('kind', 'b')
        ..setQuery('zoe');
      await Future<void>.delayed(Duration.zero);

      final second = await ListDisplayController<_Row>(_spec).load();
      expect(second.options.mode, DisplayMode.cards);
      expect(second.options.sortId, 'montant');
      expect(second.options.ascending, isFalse);
      expect(second.options.filters, {'kind': 'b'});
      expect(second.options.query, isEmpty);
    });

    test('écrans distincts, préférences distinctes', () async {
      final a = await ListDisplayController<_Row>(_spec).load();
      a.setMode(DisplayMode.compact);
      await Future<void>.delayed(Duration.zero);
      final other = ListDisplaySpec<_Row>(
        screenId: 'test.autre',
        sorts: _spec.sorts,
      );
      final b = await ListDisplayController<_Row>(other).load();
      expect(b.options.mode, DisplayMode.list);
    });

    test('préférence périmée ou illisible : réglages par défaut', () async {
      SharedPreferences.setMockInitialValues({
        'affichage.test.lignes': '{"mode":"hologramme","sort":"supprime","ascending":"oui","filters":{"kind":"zzz","ancien":"x"}}',
      });
      final stale = await ListDisplayController<_Row>(_spec).load();
      expect(stale.options.mode, DisplayMode.list);
      expect(stale.options.sortId, 'nom');
      expect(stale.options.filters, isEmpty);

      SharedPreferences.setMockInitialValues({
        'affichage.test.lignes': '{pas du json',
      });
      final broken = await ListDisplayController<_Row>(_spec).load();
      expect(broken.isCustomized, isFalse);
    });

    test('un mode que l’écran ne propose pas est refusé', () async {
      final spec = ListDisplaySpec<_Row>(
        screenId: 'test.deux',
        sorts: _spec.sorts,
        modes: const [DisplayMode.list, DisplayMode.compact],
      );
      final controller = await ListDisplayController<_Row>(spec).load();
      controller.setMode(DisplayMode.cards);
      expect(controller.options.mode, DisplayMode.list);
    });

    test(
      'réinitialiser garde la recherche, effacer les filtres vide la recherche',
      () async {
        final controller = await ListDisplayController<_Row>(_spec).load();
        controller
          ..setMode(DisplayMode.compact)
          ..setFilter('kind', 'a')
          ..setQuery('x')
          ..reset();
        expect(controller.options.mode, DisplayMode.list);
        expect(controller.options.query, 'x');
        controller
          ..setFilter('kind', 'a')
          ..clearFilters();
        expect(controller.options.filters, isEmpty);
        expect(controller.options.query, isEmpty);
      },
    );
  });

  testWidgets('feuille Affichage : choix appliqués aussitôt', (tester) async {
    final controller = await ListDisplayController<_Row>(_spec).load();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDisplaySheet(context, controller),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Affichage'), findsOneWidget);

    await tester.tap(find.text('Compact'));
    await tester.tap(find.text('Montant'));
    await tester.tap(find.text('Facture'));
    await tester.pump();
    expect(controller.options.mode, DisplayMode.compact);
    expect(controller.options.sortId, 'montant');
    expect(controller.options.filters, {'kind': 'b'});

    await tester.tap(find.text('Réinitialiser'));
    await tester.pump();
    expect(controller.isCustomized, isFalse);
    await tester.tap(find.text('Terminé'));
    await tester.pumpAndSettle();
    expect(find.text('Affichage'), findsNothing);
  });
}
