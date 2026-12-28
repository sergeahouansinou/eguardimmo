import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/services/url_opener.dart';
import '../../../../core/state/load_state.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/state_message.dart';
import '../../properties/models/property.dart';
import '../../properties/models/rights.dart';
import '../../properties/viewmodels/properties_list_viewmodel.dart';
import '../../ui/ag_controls.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_count_title.dart';
import '../../units/widgets/ag_notice.dart';
import '../../units/widgets/ag_pinned_root_page.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/place_draft.dart';
import '../models/place_map_link.dart';
import '../models/place_models.dart';
import '../viewmodels/places_home_viewmodel.dart';
import '../widgets/place_row_tile.dart';
import '../widgets/places_filter_sheet.dart';

class const PlacesHomeScreen({super.key}) extends StatelessWidget {
  Future<void> _create(BuildContext context) async {
    final list = context.read<PropertiesListViewModel>();
    final id = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlaceForm,
      arguments: PlaceFormArgs(
        defaultCountry:
            list.state.dataOrNull?.items.firstOrNull?.address.country,
      ),
    );
    if (!context.mounted) return;
    unawaited(list.load());
    if (id is String) {
      await Navigator.pushNamed<Object?>(
        context,
        RouteName.agencyPlace,
        arguments: ResourceArgs(id),
      );
      if (context.mounted) unawaited(list.load());
    }
  }

  Future<void> _open(BuildContext context, PropertySummary place) async {
    final list = context.read<PropertiesListViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlace,
      arguments: ResourceArgs(place.id),
    );
    if (context.mounted) unawaited(list.load());
  }

  Future<void> _openMap(BuildContext context, PropertySummary place) async {
    final opened = await context.read<UrlOpener>().open(
      PlaceMapLink.uri(place.address),
    );
    if (!context.mounted) return;
    showAgNotice(
      context,
      opened
          ? 'Ouverture de ${place.name} dans Plans'
          : 'Impossible d’ouvrir la carte',
      error: !opened,
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = context.watch<PropertiesListViewModel>();
    final model = context.watch<PlacesHomeViewModel>();
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final data = list.state.dataOrNull;
    final filter = model.filter;
    final places = data?.items ?? const <PropertySummary>[];
    final shown = filter.apply(places);
    const types = <(PropertyType?, String)>[
      (null, 'Tous'),
      (PropertyType.building, 'Immeubles'),
      (PropertyType.house, 'Maisons'),
      (PropertyType.complex, 'Ensembles'),
    ];
    return AgPinnedRootPage(
      title: 'Emplacements',
      titleTrailing: AgStatusSelect(
        label: 'Type de site',
        options: [for (final (_, label) in types) label],
        selected: types.indexWhere((entry) => entry.$1 == filter.type),
        onSelected: (index) {
          final type = types[index].$1;
          model.update(
            type == null
                ? filter.copyWith(clearType: true)
                : filter.copyWith(type: type),
          );
        },
      ),
      actions: [
        if (canWrite)
          AgIconAction(
            icon: AgIcons.add,
            tooltip: 'Nouvel emplacement',
            onPressed: () => _create(context),
          ),
        AgIconAction(
          icon: AgIcons.filter,
          tooltip: 'Filtres',
          color: filter.isDefault ? AgColors.accent : AgColors.accentDark,
          onPressed: () =>
              showPlacesFilterSheet(context, cities: citiesOf(places)),
        ),
      ],
      onRefresh: list.load,
      pinned: AgSearchField(
        hint: 'Nom, rue, ville, code postal…',
        semanticLabel: 'Rechercher un emplacement',
        onChanged: (value) => model.update(filter.copyWith(query: value)),
      ),
      children: [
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
                    ? '${shown.length} emplacements'
                    : '${shown.length} emplacement',
              ),
              if (shown.isEmpty)
                const AgEmpty(
                  title: 'Aucun emplacement trouvé',
                  message: 'Modifiez votre recherche ou vos filtres.',
                  icon: AgIcons.pin,
                )
              else
                AgRegistre(
                  children: [
                    for (final place in shown)
                      PlaceRowTile(
                        key: ValueKey(place.id),
                        place: place,
                        onTap: () => _open(context, place),
                        onMap: () => _openMap(context, place),
                      ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}
