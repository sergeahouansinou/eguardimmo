import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/idempotent_writes.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../properties/models/rights.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_sheets.dart';
import '../../ui/ag_style.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/movement_kind.dart';
import '../models/stock_args.dart';
import '../models/stock_item.dart';
import '../viewmodels/stock_item_viewmodel.dart';
import '../widgets/stock_detail_parts.dart';
import '../widgets/stock_icons.dart';
import '../widgets/stock_item_menu.dart';
import '../widgets/stock_movement_tile.dart';
import '../widgets/stock_section_title.dart';

class const StockItemScreen({super.key}) extends StatelessWidget {
  Future<void> _push(
    BuildContext context,
    String route,
    Object? arguments,
  ) async {
    final model = context.read<StockItemViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (context.mounted) unawaited(model.load());
  }

  Future<void> _menu(BuildContext context, StockItem item) async {
    final action = await showStockItemMenu(context, active: item.active);
    if (action == null || !context.mounted) return;
    switch (action) {
      case StockItemAction.edit:
        await _push(
          context,
          RouteName.agencyStockItemForm,
          StockItemFormArgs(itemId: item.id),
        );
      case StockItemAction.toggle:
        final model = context.read<StockItemViewModel>();
        final result = await model.toggleActive();
        if (!context.mounted) return;
        switch (result) {
          case WriteDone():
            showAgToast(
              context,
              item.active ? 'Article désactivé' : 'Article activé',
            );
          case WriteRefused(:final message):
            showAgToast(context, message);
          case WriteIgnored():
            break;
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<StockItemViewModel>();
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final detail = model.state.dataOrNull;
    return AgSubPage(
      title: 'Détail article',
      actions: [
        if (canWrite && detail != null)
          AgIconAction(
            icon: AgIcons.more,
            tooltip: 'Actions sur l’article',
            onPressed: () => _menu(context, detail.item),
          ),
      ],
      body: switch (model.state) {
        _ when detail != null => _Body(
          detail: detail,
          canWrite: canWrite,
          onReload: model.load,
          onPush: (route, arguments) => _push(context, route, arguments),
        ),
        Failed(:final message) => StateMessage(
          message: message,
          actionLabel: 'Réessayer',
          onAction: model.load,
        ),
        _ => const Skeleton(kind: SkeletonKind.detail),
      },
    );
  }
}

class const _Body({
  required final ItemDetail detail,
  required final bool canWrite,
  required final Future<void> Function() onReload,
  required final Future<void> Function(String route, Object? arguments) onPush,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final item = detail.item;
    final restock = item.lastRestockAt;
    final property = item.property;
    final movements = detail.movements;
    final lot = item.unitRef;
    return AgSubPage.list(
      top: 6,
      onRefresh: onReload,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      item.name,
                      style: AgText.of(16, 22, weight: FontWeight.w700),
                    ),
                  ),
                ),
                Text(item.reference, style: AgText.tiny),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                _Tag(item.category.label, AgColors.successDark),
                _Tag(item.unit, AgColors.muted),
                _Tag(
                  item.active ? 'Actif' : 'Inactif',
                  item.active ? AgColors.successDark : AgColors.muted,
                ),
              ],
            ),
          ],
        ),
        StockLevelCard(
          item: item,
          restock: restock == null
              ? null
              : Formatters.dateLong(restock.toLocal()),
        ),
        if (item.low) StockLowBanner(minimum: item.minQuantity),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StockSectionTitle(title: 'Informations'),
            const SizedBox(height: 10),
            StockFacts(
              facts: [
                StockFact(label: 'Catégorie', value: item.category.label),
                StockFact(label: 'Unité', value: item.unit),
                if (item.supplier case final supplier?)
                  StockFact(label: 'Fournisseur', value: supplier.name),
                if (lot != null) StockFact(label: 'Lot', value: lot.name),
                if (item.location case final location?)
                  StockFact(label: 'Emplacement', value: location),
                if (item.barcode case final barcode?)
                  StockFact(label: 'Code-barres', value: barcode),
                StockFact(
                  label: 'Créé le',
                  value: Formatters.dateTime(item.createdAt.toLocal()),
                ),
              ],
              footnote: item.notes == null ? null : 'Notes : ${item.notes}',
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StockSectionTitle(title: 'Coûts'),
            const SizedBox(height: 10),
            StockFacts(
              facts: [
                StockFact(
                  label: 'Coût unitaire',
                  value: Formatters.money(
                    item.unitCostMinor,
                    currency: item.currency,
                  ),
                ),
                StockFact(
                  label: 'Valeur totale',
                  value: Formatters.money(
                    item.valueMinor,
                    currency: item.currency,
                  ),
                  color: AgColors.successDark,
                ),
              ],
            ),
          ],
        ),
        if (property != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const StockSectionTitle(title: 'Propriété'),
              const SizedBox(height: 10),
              _PropertyLink(
                name: property.name,
                onTap: () =>
                    onPush(RouteName.agencyProperty, ResourceArgs(property.id)),
              ),
            ],
          ),
        if (canWrite && item.active)
          Row(
            spacing: 8,
            children: [
              StockQuickAction(
                label: 'Réappro.',
                icon: StockIcons.kind(MovementKind.entry),
                color: AgColors.accent,
                filled: true,
                onTap: () => onPush(
                  RouteName.agencyStockMovementForm,
                  StockMovementArgs(itemId: item.id, kind: MovementKind.entry),
                ),
              ),
              StockQuickAction(
                label: 'Sortie',
                icon: StockIcons.kind(MovementKind.exit),
                color: AgColors.error,
                onTap: () => onPush(
                  RouteName.agencyStockMovementForm,
                  StockMovementArgs(itemId: item.id, kind: MovementKind.exit),
                ),
              ),
              StockQuickAction(
                label: 'Ajuster',
                icon: StockIcons.kind(MovementKind.adjust),
                color: AgColors.warningDark,
                onTap: () => onPush(
                  RouteName.agencyStockMovementForm,
                  StockMovementArgs(itemId: item.id, kind: MovementKind.adjust),
                ),
              ),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StockSectionTitle(
              title: 'Derniers mouvements (${movements.length})',
              rule: false,
            ),
            const SizedBox(height: 10),
            if (movements.isEmpty)
              Text('Aucun mouvement enregistré.', style: AgText.small)
            else
              AgRegistre(
                children: [
                  for (final movement in movements)
                    StockMovementTile(
                      key: ValueKey(movement.id),
                      movement: movement,
                      showItem: false,
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}

class const _Tag(final String label, final Color color)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    label,
    style: AgText.of(12, 16, weight: FontWeight.w600, color: color),
  );
}

class const _PropertyLink({
  required final String name,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Bien : $name',
    excludeSemantics: true,
    child: Material(
      color: AgColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgLayout.radius),
        side: const BorderSide(color: AgColors.control),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgLayout.radius),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            spacing: 10,
            children: [
              const Icon(
                StockIcons.building,
                size: 20,
                color: AgColors.accentDark,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Bien', style: AgText.tiny),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.of(14, 20, weight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const Icon(AgIcons.chevron, size: 16, color: AgColors.muted),
            ],
          ),
        ),
      ),
    ),
  );
}
