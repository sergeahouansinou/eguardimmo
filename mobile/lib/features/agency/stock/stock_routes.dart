import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../properties/services/catalog_service.dart';
import '../services/agency_access_service.dart';
import '../shared/agency_scope.dart';
import '../shared/lookup_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import 'models/movement_kind.dart';
import 'models/stock_args.dart';
import 'screens/stock_home_screen.dart';
import 'screens/stock_item_form_screen.dart';
import 'screens/stock_item_screen.dart';
import 'screens/stock_movement_form_screen.dart';
import 'services/stock_service.dart';
import 'viewmodels/stock_item_form_viewmodel.dart';
import 'viewmodels/stock_item_viewmodel.dart';
import 'viewmodels/stock_items_viewmodel.dart';
import 'viewmodels/stock_movement_form_viewmodel.dart';
import 'viewmodels/stock_movements_viewmodel.dart';
import 'viewmodels/stock_stats_viewmodel.dart';

Widget? stockPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyStockHome => _home(),
  RouteName.agencyStockItem => switch (arguments) {
    final ResourceArgs args when args.isValid => _item(args.id),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyStockItemForm => switch (arguments ??
      const StockItemFormArgs()) {
    final StockItemFormArgs args when args.isValid => _itemForm(args.itemId),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyStockMovementForm => switch (arguments ??
      const StockMovementArgs()) {
    final StockMovementArgs args when args.isValid => _movementForm(args),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

Widget _home() => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => StockService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) =>
          StockItemsViewModel(c.read<StockService>(), organization)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          StockMovementsViewModel(c.read<StockService>(), organization)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          StockStatsViewModel(c.read<StockService>(), organization)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    ),
  ],
  child: const StockHomeScreen(),
);

Widget _item(String id) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => StockService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('article-$id'),
      create: (c) =>
          StockItemViewModel(c.read<StockService>(), organization, id)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    ),
  ],
  child: const StockItemScreen(),
);

Widget _itemForm(String? itemId) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => StockService(c.read<ApiClient>())),
    Provider(create: (c) => CatalogService(c.read<ApiClient>())),
    Provider(create: (c) => LookupService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('article-form-${itemId ?? 'nouveau'}'),
      create: (c) => StockItemFormViewModel(
        c.read<StockService>(),
        c.read<CatalogService>(),
        organization,
        itemId: itemId,
      )..load(),
    ),
  ],
  child: const StockItemFormScreen(),
);

Widget _movementForm(StockMovementArgs args) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => StockService(c.read<ApiClient>())),
    Provider(create: (c) => LookupService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('mouvement-${args.itemId ?? 'libre'}'),
      create: (c) => StockMovementFormViewModel(
        c.read<StockService>(),
        organization,
        itemId: args.itemId,
      )..load(),
    ),
  ],
  child: StockMovementFormScreen(kind: args.kind ?? MovementKind.entry),
);
