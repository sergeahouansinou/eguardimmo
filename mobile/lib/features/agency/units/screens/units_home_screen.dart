import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../leases/models/lease_action_args.dart';
import '../../properties/models/drafts.dart';
import '../../properties/models/rights.dart';
import '../../properties/viewmodels/unit_list_viewmodel.dart';
import '../../shared/lookup_models.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/unit_row_display.dart';
import '../models/units_filter.dart';
import '../viewmodels/units_home_viewmodel.dart';
import '../widgets/ag_count_title.dart';
import '../widgets/ag_extra_icons.dart';
import '../widgets/ag_notice.dart';
import '../widgets/unit_menu_sheet.dart';
import '../widgets/unit_row_tile.dart';
import '../widgets/units_filter_sheet.dart';

class const UnitsHomeScreen({super.key}) extends StatelessWidget {
  Future<void> _create(BuildContext context) async {
    final list = context.read<UnitListViewModel>();
    final id = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyUnitForm,
      arguments: const UnitFormArgs(),
    );
    if (!context.mounted) return;
    unawaited(list.load());
    if (id is String) {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyUnit,
        arguments: ResourceArgs(id),
      );
      if (context.mounted) unawaited(list.load());
    }
  }

  Future<void> _open(BuildContext context, UnitRow row) async {
    final list = context.read<UnitListViewModel>();
    final model = context.read<UnitsHomeViewModel>();
    final all = list.state.dataOrNull?.rows ?? const <UnitRow>[];
    final canWrite =
        context
            .read<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final unit = row.unit;
    final action = await showUnitMenu(
      context,
      title: '${unit.type.label} ${unit.reference}',
      canWrite: canWrite,
      canLease: UnitRowDisplay.canLease(row),
      archived: unit.isArchived,
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case UnitMenuAction.edit:
        await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyUnitForm,
          arguments: UnitFormArgs(unitId: unit.id),
        );
        if (context.mounted) unawaited(list.load());
      case UnitMenuAction.property:
        await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyProperty,
          arguments: ResourceArgs(unit.propertyId),
        );
        if (context.mounted) unawaited(list.load());
      case UnitMenuAction.lease:
        await Navigator.pushNamed<Object?>(
          context,
          RouteName.agencyLeaseForm,
          arguments: LeaseFormArgs(
            unit: UnitOption(
              id: unit.id,
              reference: unit.reference,
              propertyId: unit.propertyId,
              propertyName: unit.propertyName,
              typeLabel: unit.type.label,
            ),
          ),
        );
        if (context.mounted) unawaited(list.load());
      case UnitMenuAction.archive || UnitMenuAction.restore:
        final result = await model.toggleArchive(row, all);
        if (!context.mounted) return;
        showAgNotice(context, result.message, error: result.error);
        if (!result.error) unawaited(list.load());
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<UnitListViewModel>();
    final model = context.watch<UnitsHomeViewModel>();
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final data = list.state.dataOrNull;
    final filter = model.filter;
    final rows = data?.rows ?? const <UnitRow>[];
    final shown = filter.apply(rows);
    return AgRootPage(
      title: 'Inventaires & Unités',
      actions: [
        if (canWrite)
          AgIconAction(
            icon: AgIcons.add,
            tooltip: 'Nouvelle unité',
            onPressed: () => _create(context),
          ),
      ],
      onRefresh: list.load,
      children: [
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: AgSearchField(
                hint: 'Référence, type, propriété…',
                semanticLabel: 'Rechercher une unité',
                onChanged: (value) =>
                    model.update(filter.copyWith(query: value)),
              ),
            ),
            AgSquareButton(
              icon: AgIcons.filter,
              tooltip: 'Filtres',
              active: !filter.isDefault,
              onPressed: () =>
                  showUnitsFilterSheet(context, properties: propertiesOf(rows)),
            ),
          ],
        ),
        AgChipRow<UnitCategory>(
          label: 'Type d’unité',
          options: [
            for (final category in UnitCategory.values)
              (category, category.label),
          ],
          selected: filter.category,
          onSelected: (category) =>
              model.update(filter.copyWith(category: category)),
        ),
        if (data == null)
          switch (list.state) {
            Failed(:final message) => StateMessage(
              message: message,
              actionLabel: 'Réessayer',
              onAction: list.load,
            ),
            _ => const Skeleton(),
          }
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AgCountTitle(
                title: shown.length > 1
                    ? '${shown.length} unités'
                    : '${shown.length} unité',
              ),
              if (shown.isEmpty)
                const AgEmpty(
                  title: 'Aucune unité trouvée',
                  message: 'Modifiez votre recherche ou vos filtres.',
                  icon: AgExtraIcons.archive,
                )
              else
                AgRegistre(
                  children: [
                    for (final row in shown)
                      UnitRowTile(
                        key: ValueKey(row.unit.id),
                        row: row,
                        all: rows,
                        organization: list.organization,
                        onTap: () => _open(context, row),
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}
