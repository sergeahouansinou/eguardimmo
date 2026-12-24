import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../properties/services/properties_service.dart';
import '../properties/viewmodels/properties_list_viewmodel.dart';
import '../services/agency_access_service.dart';
import '../shared/agency_scope.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import 'models/place_draft.dart';
import 'screens/place_form_screen.dart';
import 'screens/place_manual_address_screen.dart';
import 'screens/place_map_screen.dart';
import 'screens/place_screen.dart';
import 'screens/places_home_screen.dart';
import 'viewmodels/place_form_viewmodel.dart';
import 'viewmodels/place_viewmodel.dart';
import 'viewmodels/places_home_viewmodel.dart';

Widget? placesPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyPlacesHome => _home(),
  RouteName.agencyPlace => switch (arguments) {
    final ResourceArgs args when args.isValid => _detail(args.id),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyPlaceForm => switch (arguments) {
    null => _form(const PlaceFormArgs()),
    final PlaceFormArgs args when _valid(args.placeId) => _form(args),
    final ResourceArgs args when args.isValid => _form(
      PlaceFormArgs(placeId: args.id),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyPlaceMap => switch (arguments) {
    final PlaceAddressArgs args => _map(args),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyPlaceManualAddress => switch (arguments) {
    final PlaceAddressArgs args => PlaceManualAddressScreen(args: args),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

bool _valid(String? id) => id == null || ResourceArgs(id).isValid;

Widget _home() => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => PropertiesService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) =>
          PropertiesListViewModel(c.read<PropertiesService>(), organization)
            ..load(),
    ),
    ChangeNotifierProvider(create: (_) => PlacesHomeViewModel()),
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    ),
  ],
  child: const PlacesHomeScreen(),
);

Widget _detail(String id) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => PropertiesService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) =>
          PlaceViewModel(c.read<PropertiesService>(), organization, id)..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
            ..load(),
    ),
  ],
  child: const PlaceScreen(),
);

Widget _form(PlaceFormArgs args) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => PropertiesService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) => PlaceFormViewModel(
        c.read<PropertiesService>(),
        organization,
        placeId: args.placeId,
      )..load(),
    ),
  ],
  child: PlaceFormScreen(defaultCountry: args.defaultCountry),
);

Widget _map(PlaceAddressArgs args) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => PropertiesService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      create: (c) =>
          PropertiesListViewModel(c.read<PropertiesService>(), organization)
            ..load(),
    ),
  ],
  child: PlaceMapScreen(draft: args.draft),
);
