import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../properties/models/rights.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_glyph.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_headers.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/movement_kind.dart';
import '../models/stock_args.dart';
import '../models/stock_category.dart';
import '../models/stock_item.dart';
import '../models/stock_movement.dart';
import '../models/stock_stats.dart';
import '../viewmodels/paged_stock_viewmodel.dart';
import '../viewmodels/stock_items_viewmodel.dart';
import '../viewmodels/stock_movements_viewmodel.dart';
import '../viewmodels/stock_stats_viewmodel.dart';
import '../widgets/category_filter.dart';
import '../widgets/stock_add_sheet.dart';
import '../widgets/stock_empty.dart';
import '../widgets/stock_icons.dart';
import '../widgets/stock_item_tile.dart';
import '../widgets/stock_movement_tile.dart';
import '../widgets/stock_stats_view.dart';
import '../widgets/stock_tabs.dart';

class const StockHomeScreen({super.key}) extends StatefulWidget {
  @override
  State<StockHomeScreen> createState() => _StockHomeScreenState();
}

class _StockHomeScreenState() extends State<StockHomeScreen> {
  static const _tabs = ['Articles', 'Mouvements', 'Stats'];
  static const _debounce = Duration(milliseconds: 350);

  final _search = TextEditingController();
  Timer? _timer;
  int _tab = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() => Future.wait([
    context.read<StockItemsViewModel>().load(),
    context.read<StockMovementsViewModel>().load(),
    context.read<StockStatsViewModel>().load(),
  ]);

  void _onSearch(String value) {
    _timer?.cancel();
    final items = context.read<StockItemsViewModel>();
    _timer = Timer(_debounce, () => unawaited(items.search(value)));
  }

  Future<void> _push(String route, Object? arguments) async {
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (mounted) unawaited(_reload());
  }

  Future<void> _add() async {
    final choice = await showStockAddSheet(context);
    if (choice == null || !mounted) return;
    switch (choice) {
      case NewItem():
        await _push(RouteName.agencyStockItemForm, const StockItemFormArgs());
      case NewMovement(:final kind):
        await _push(
          RouteName.agencyStockMovementForm,
          StockMovementArgs(kind: kind),
        );
    }
  }

  Future<void> _openItem(String id) =>
      _push(RouteName.agencyStockItem, ResourceArgs(id));

  void _select(StockItemsViewModel items, int index) {
    if (index == 0) {
      unawaited(items.showAll());
    } else if (index == 1) {
      unawaited(items.showLow());
    } else {
      unawaited(items.showCategory(StockCategory.values[index - 2]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<StockItemsViewModel>();
    final movements = context.watch<StockMovementsViewModel>();
    final stats = context.watch<StockStatsViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.canEditProperties ?? false;
    return Scaffold(
      backgroundColor: AgColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AgRootHeader(
              actions: [
                if (canWrite && _tab != 2)
                  AgIconAction(
                    icon: AgIcons.add,
                    tooltip: 'Ajouter',
                    onPressed: _add,
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Semantics(
                  header: true,
                  child: Text('Inventaire / Stock', style: AgText.big),
                ),
              ),
            ),
            StockTabs(
              labels: _tabs,
              selected: _tab,
              onSelected: (index) => setState(() => _tab = index),
            ),
            if (_tab == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
                child: _SearchRow(
                  items: items,
                  stats: stats.state.dataOrNull,
                  search: _search,
                  onSearch: _onSearch,
                  onSelect: (index) => _select(items, index),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _reload,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    10,
                    16,
                    10,
                    16 + AgRootPage.tabsReserve,
                  ),
                  children: [
                    switch (_tab) {
                      0 => _ItemsTab(
                        items: items,
                        stats: stats.state.dataOrNull,
                        onSelect: (index) => _select(items, index),
                        onOpen: _openItem,
                        canWrite: canWrite,
                      ),
                      1 => _MovementsTab(movements: movements),
                      _ => _StatsTab(stats: stats, onOpen: _openItem),
                    },
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _SearchRow({
  required final StockItemsViewModel items,
  required final StockStats? stats,
  required final TextEditingController search,
  required final ValueChanged<String> onSearch,
  required final ValueChanged<int> onSelect,
}) extends StatelessWidget {
  List<FilterOption> _options() => [
    (label: 'Toutes', count: stats?.total),
    (label: 'Stock bas', count: stats?.low),
    for (final category in StockCategory.values)
      (label: category.label, count: stats?.countOf(category)),
  ];

  int get _selected => switch (items.scope) {
    ItemScope.all => 0,
    ItemScope.low => 1,
    ItemScope.category => 2 + StockCategory.values.indexOf(items.category!),
  };

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Expanded(
        child: AgSearchField(
          hint: 'Article, fournisseur…',
          semanticLabel: 'Rechercher un article',
          controller: search,
          onChanged: onSearch,
        ),
      ),
      StockFilterSelect(
        label: 'Filtrer par catégorie',
        options: _options(),
        selected: _selected,
        onSelected: onSelect,
      ),
    ],
  );
}

class const _ItemsTab({
  required final StockItemsViewModel items,
  required final StockStats? stats,
  required final ValueChanged<int> onSelect,
  required final ValueChanged<String> onOpen,
  required final bool canWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final lowCount = stats?.low ?? 0;
    final rows = items.state.dataOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (lowCount > 0 && items.scope != ItemScope.low)
          _LowAlert(count: lowCount, onTap: () => onSelect(1)),
        switch (items.state) {
          _ when rows != null => _ItemRows(
            rows: rows,
            items: items,
            onOpen: onOpen,
            canWrite: canWrite,
          ),
          Failed(:final message) => StateMessage(
            message: message,
            actionLabel: 'Réessayer',
            onAction: items.load,
          ),
          _ => const Skeleton(),
        },
      ],
    );
  }
}

class const _ItemRows({
  required final PagedRows<StockItem> rows,
  required final StockItemsViewModel items,
  required final ValueChanged<String> onOpen,
  required final bool canWrite,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (rows.items.isEmpty) {
      return StockEmpty(
        title: 'Aucun article trouvé',
        message: items.filtered
            ? 'Modifiez votre recherche ou vos filtres.'
            : canWrite
            ? 'Ajoutez votre premier article avec le bouton +.'
            : 'Aucun article n’est encore enregistré.',
        icon: AgGlyph(AgGlyphs.box, size: 32, color: AgColors.accent),
      );
    }
    return Column(
      spacing: 12,
      children: [
        AgRegistre(
          children: [
            for (final item in rows.items)
              StockItemTile(
                key: ValueKey(item.id),
                item: item,
                onTap: () => onOpen(item.id),
              ),
          ],
        ),
        if (rows.hasMore)
          StockMoreButton(
            busy: items.loadingMore,
            failure: items.moreFailure,
            onPressed: items.loadMore,
          ),
      ],
    );
  }
}

class const _LowAlert({
  required final int count,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Voir les articles sous le seuil minimum',
    excludeSemantics: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Ink(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        decoration: BoxDecoration(
          color: AgColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AgColors.control),
        ),
        child: Row(
          spacing: 10,
          children: [
            Icon(StockIcons.alert, size: 20, color: AgColors.error),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    count > 1
                        ? '$count articles sous le seuil minimum'
                        : '1 article sous le seuil minimum',
                    style: AgText.row,
                  ),
                  Text('Réapprovisionnement recommandé', style: AgText.tiny),
                ],
              ),
            ),
            Text('Voir', style: AgText.linkSmall),
          ],
        ),
      ),
    ),
  );
}

class const _MovementsTab({required final StockMovementsViewModel movements})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = movements.state.dataOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AgStatusSelect(
            label: 'Type de mouvement',
            options: [
              'Tous',
              for (final kind in MovementKind.values) kind.plural,
            ],
            selected: movements.kind == null ? 0 : movements.kind!.index + 1,
            onSelected: (index) => movements.filterBy(
              index == 0 ? null : MovementKind.values[index - 1],
            ),
          ),
        ),
        switch (movements.state) {
          _ when rows != null => _MovementRows(
            rows: rows,
            movements: movements,
          ),
          Failed(:final message) => StateMessage(
            message: message,
            actionLabel: 'Réessayer',
            onAction: movements.load,
          ),
          _ => const Skeleton(),
        },
      ],
    );
  }
}

class const _MovementRows({
  required final PagedRows<StockMovement> rows,
  required final StockMovementsViewModel movements,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (rows.items.isEmpty) {
      return StockEmpty(
        title: 'Aucun mouvement trouvé',
        message: 'Choisissez un autre type de mouvement.',
        icon: Icon(
          const IconData(0xf50b, fontFamily: 'AuthIcons'),
          size: 32,
          color: AgColors.accent,
        ),
      );
    }
    return Column(
      spacing: 12,
      children: [
        AgRegistre(
          children: [
            for (final movement in rows.items)
              StockMovementTile(key: ValueKey(movement.id), movement: movement),
          ],
        ),
        if (rows.hasMore)
          StockMoreButton(
            busy: movements.loadingMore,
            failure: movements.moreFailure,
            onPressed: movements.loadMore,
          ),
      ],
    );
  }
}

class const _StatsTab({
  required final StockStatsViewModel stats,
  required final ValueChanged<String> onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final data = stats.state.dataOrNull;
    if (data != null) return StockStatsView(stats: data, onOpenItem: onOpen);
    return switch (stats.state) {
      Failed(:final message) => StateMessage(
        message: message,
        actionLabel: 'Réessayer',
        onAction: stats.load,
      ),
      _ => const Skeleton(),
    };
  }
}
