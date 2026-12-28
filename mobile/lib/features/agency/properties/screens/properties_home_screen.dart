import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_pinned_root_page.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../display/property_display_specs.dart';
import '../models/drafts.dart';
import '../models/lot_args.dart';
import '../models/properties_filter.dart';
import '../models/property.dart';
import '../models/rights.dart';
import '../viewmodels/properties_home_viewmodel.dart';
import '../viewmodels/properties_list_viewmodel.dart';
import '../viewmodels/unit_list_viewmodel.dart';
import '../widgets/lot_icons.dart';
import '../widgets/properties_filter_sheet.dart';
import '../widgets/property_menu_sheet.dart';
import '../widgets/property_tile.dart';

class const PropertiesHomeScreen({super.key}) extends StatelessWidget {
  Future<void> _create(BuildContext context) async {
    final list = context.read<PropertiesListViewModel>();
    final units = context.read<UnitListViewModel>();
    await Navigator.pushNamed<Object?>(context, RouteName.agencyPropertyType);
    if (!context.mounted) return;
    unawaited(list.load());
    unawaited(units.load());
  }

  Future<void> _push(
    BuildContext context,
    String route,
    Object? arguments,
  ) async {
    final list = context.read<PropertiesListViewModel>();
    final units = context.read<UnitListViewModel>();
    await Navigator.pushNamed<Object?>(context, route, arguments: arguments);
    if (!context.mounted) return;
    unawaited(list.load());
    unawaited(units.load());
  }

  Future<void> _more(
    BuildContext context,
    PropertyRow row, {
    required bool canWrite,
  }) async {
    final property = row.property;
    final action = await showPropertyMenu(
      context,
      title: property.name,
      canWrite: canWrite,
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case PropertyMenuAction.open:
        await _push(
          context,
          RouteName.agencyProperty,
          ResourceArgs(property.id),
        );
      case PropertyMenuAction.edit:
        await _push(
          context,
          RouteName.agencyPropertyForm,
          PropertyFormArgs(propertyId: property.id),
        );
      case PropertyMenuAction.units:
        await _push(
          context,
          RouteName.agencyPropertyUnits,
          ResourceArgs(property.id),
        );
      case PropertyMenuAction.gallery:
        await _push(
          context,
          RouteName.agencyPropertyGallery,
          ResourceArgs(property.id),
        );
      case PropertyMenuAction.listing:
        await _push(
          context,
          RouteName.agencyListingActions,
          ListingActionsArgs(
            propertyId: property.id,
            propertyName: property.name,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<PropertiesListViewModel>();
    final units = context.watch<UnitListViewModel>();
    final model = context.watch<PropertiesHomeViewModel>();
    final access = context.watch<AgencyAccessViewModel>().state.dataOrNull;
    final canWrite = access?.canEditProperties ?? false;
    final filter = model.filter;
    final data = list.state.dataOrNull;
    final covers = units.state.dataOrNull?.covers ?? const {};
    final rows = [
      for (final property in data?.items ?? const <PropertySummary>[])
        PropertyRow(property: property, cover: covers[property.id]),
    ];
    final shown = filter.apply(rows);
    const statuses = PropertyStatusFilter.values;
    return AgPinnedRootPage(
      title: 'Propriétés',
      titleTrailing: AgStatusSelect(
        label: 'Statut',
        options: [for (final status in statuses) status.label],
        selected: statuses.indexOf(filter.status),
        onSelected: (index) =>
            model.update(filter.copyWith(status: statuses[index])),
      ),
      actions: [
        if (canWrite)
          AgIconAction(
            icon: AgIcons.add,
            tooltip: 'Nouvelle propriété',
            onPressed: () => _create(context),
          ),
        AgIconAction(
          icon: AgIcons.filter,
          tooltip: 'Filtrer les propriétés',
          color: filter.hasFilter ? AgColors.accentDark : AgColors.accent,
          onPressed: () => showPropertiesFilterSheet(context),
        ),
      ],
      onRefresh: () async {
        await Future.wait([list.load(), units.load()]);
      },
      pinned: AgSearchField(
        hint: 'Rechercher un bien, une ville…',
        semanticLabel: 'Rechercher une propriété',
        onChanged: (value) => model.update(filter.copyWith(query: value)),
      ),
      children: [
        if (filter.hasFilter)
          _ActiveFilter(summary: filter.summary, onReset: model.reset),
        if (access != null && !canWrite)
          const AgInfoBanner(
            text: 'Lecture seule : votre rôle ne permet pas de modifier les biens et les lots.',
          ),
        if (data?.truncated ?? false)
          const AgInfoBanner(
            text: 'Liste limitée aux premiers biens : utilisez la recherche pour retrouver les autres.',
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
        else if (shown.isEmpty)
          const AgEmpty(
            title: 'Aucune propriété trouvée',
            message: 'Modifiez votre recherche ou vos filtres.',
            icon: LotIcons.rooms,
          )
        else
          AgRegistre(
            children: [
              for (final row in shown)
                PropertyTile(
                  key: ValueKey(row.property.id),
                  row: row,
                  organization: list.organization,
                  onTap: () => _push(
                    context,
                    RouteName.agencyProperty,
                    ResourceArgs(row.property.id),
                  ),
                  onMore: () => _more(context, row, canWrite: canWrite),
                ),
            ],
          ),
      ],
    );
  }
}

class const _ActiveFilter({
  required final String summary,
  required final VoidCallback onReset,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    children: [
      Text(
        'Filtre actif : $summary',
        style: AgText.of(
          12,
          16,
          weight: FontWeight.w500,
          color: AgColors.text2,
        ),
      ),
      Semantics(
        button: true,
        label: 'Initialiser le filtre',
        excludeSemantics: true,
        child: InkWell(
          onTap: onReset,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              widthFactor: 1,
              child: Text('Initialiser le filtre', style: AgText.linkSmall),
            ),
          ),
        ),
      ),
    ],
  );
}
