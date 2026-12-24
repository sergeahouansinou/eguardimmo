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
import '../../ui/ag_controls.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_header_actions.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../../ui/ag_registry.dart';
import '../../ui/ag_style.dart';
import '../../units/widgets/ag_extra_icons.dart';
import '../../units/widgets/ag_notice.dart';
import '../../viewmodels/agency_access_viewmodels.dart';
import '../models/place_draft.dart';
import '../models/place_map_link.dart';
import '../models/place_models.dart';
import '../viewmodels/place_viewmodel.dart';
import '../widgets/place_info_rows.dart';
import '../widgets/place_map.dart';

class const PlaceScreen({super.key}) extends StatefulWidget {
  @override
  State<PlaceScreen> createState() => _PlaceScreenState();
}

class _PlaceScreenState() extends State<PlaceScreen> {
  PlaceMapStyle _style = PlaceMapStyle.plan;

  Future<void> _edit(PropertyDetail place) async {
    final model = context.read<PlaceViewModel>();
    await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlaceForm,
      arguments: PlaceFormArgs(placeId: place.id),
    );
    if (mounted) unawaited(model.load());
  }

  Future<void> _openMap(PropertyDetail place) async {
    final opened = await context.read<UrlOpener>().open(
      PlaceMapLink.uri(place.address),
    );
    if (!mounted) return;
    showAgNotice(
      context,
      opened
          ? 'Ouverture de l’adresse dans Plans'
          : 'Impossible d’ouvrir la carte',
      error: !opened,
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<PlaceViewModel>();
    final canWrite =
        context
            .watch<AgencyAccessViewModel>()
            .state
            .dataOrNull
            ?.canEditProperties ??
        false;
    final place = model.state.dataOrNull;
    if (place == null) {
      return AgSubPage(
        title: 'Localisation',
        body: switch (model.state) {
          Failed(:final message) => StateMessage(
            message: message,
            actionLabel: 'Réessayer',
            onAction: model.load,
          ),
          _ => const Skeleton(kind: SkeletonKind.detail),
        },
      );
    }
    final address = place.address;
    final complement = address.line2?.trim() ?? '';
    final street = address.line1.replaceFirst(
      RegExp(r'^\d+\s*(bis|ter)?\s*,?\s*'),
      '',
    );
    return AgSubPage(
      title: 'Localisation',
      actions: [
        if (canWrite)
          AgIconAction(
            icon: AgExtraIcons.edit,
            tooltip: 'Modifier l’emplacement',
            onPressed: () => _edit(place),
          ),
      ],
      dock: canWrite
          ? AgDock(
              children: [
                AgDockButton(
                  label: 'Modifier l’emplacement',
                  icon: AgExtraIcons.edit,
                  onPressed: () => _edit(place),
                ),
              ],
            )
          : null,
      body: AgSubPage.list(
        withDock: canWrite,
        top: 12,
        spacing: 12,
        onRefresh: model.load,
        children: [
          _MapCard(
            place: place,
            street: street,
            style: _style,
            onStyle: (style) => setState(() => _style = style),
          ),
          AgRegistre(
            children: [
              PlaceInfoRow(
                icon: AgExtraIcons.mapPin,
                label: 'Nom de la place',
                value: place.name,
              ),
              PlaceInfoRow(
                icon: AgIcons.flag,
                label: 'Pays',
                value: countryLabel(address.country),
              ),
              PlaceInfoRow(
                icon: AgExtraIcons.street,
                label: 'Rue',
                value: address.line1,
              ),
              if (complement.isNotEmpty)
                PlaceInfoRow(
                  icon: AgExtraIcons.complement,
                  label: 'Complément',
                  value: complement,
                ),
              if (address.postalCode.isNotEmpty)
                PlaceInfoRow(
                  icon: AgExtraIcons.postal,
                  label: 'Code postal',
                  value: address.postalCode,
                ),
              PlaceInfoRow(
                icon: AgIcons.locate,
                label: 'Ville',
                value: address.city,
              ),
            ],
          ),
          AgRegistre(
            children: [
              PlaceLinkRow(
                icon: AgExtraIcons.layers,
                label: 'Unités rattachées',
                badge: place.summary.activeUnitsCount > 0
                    ? '${place.summary.activeUnitsCount} ${place.summary.activeUnitsCount > 1 ? 'actives' : 'active'}'
                    : null,
                onTap: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyProperty,
                  arguments: ResourceArgs(place.id, tab: 1),
                ),
              ),
              PlaceLinkRow(
                icon: AgExtraIcons.building,
                label: 'Voir la propriété',
                onTap: () => Navigator.pushNamed<Object?>(
                  context,
                  RouteName.agencyProperty,
                  arguments: ResourceArgs(place.id),
                ),
              ),
              PlaceLinkRow(
                icon: AgIcons.compass,
                label: 'Ouvrir dans Plans',
                onTap: () => _openMap(place),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _MapCard({
  required final PropertyDetail place,
  required final String street,
  required final PlaceMapStyle style,
  required final ValueChanged<PlaceMapStyle> onStyle,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final address = place.address;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgLayout.radius),
        border: Border.all(color: AgColors.control),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgLayout.radius - 1),
        child: SizedBox(
          height: 236,
          child: PlaceMapCanvas(
            layout: PlaceMapLayout.detail,
            style: style,
            pin: const Offset(.42, .42),
            tip: place.name,
            semanticLabel: 'Carte : ${place.name}, ${address.oneLine}',
            labels: [
              if (street.isNotEmpty)
                PlaceMapLabel(
                  text: street,
                  at: const Offset(.06, .24),
                  degrees: -5,
                ),
            ],
            overlays: [
              Positioned(
                top: 8,
                right: 8,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 150),
                  child: IntrinsicWidth(
                    child: AgSegments<PlaceMapStyle>(
                      label: 'Type de carte',
                      options: const [
                        (PlaceMapStyle.plan, 'Plan'),
                        (PlaceMapStyle.hybrid, 'Hybride'),
                      ],
                      selected: style,
                      onSelected: onStyle,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
