import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../services/agency_access_service.dart';
import '../shared/agency_scope.dart';
import '../units/viewmodels/units_home_viewmodel.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../visits/listings/services/listings_service.dart';
import '../visits/listings/viewmodels/listing_viewmodel.dart';
import 'models/lot_args.dart';
import 'screens/listing_actions_screen.dart';
import 'screens/property_gallery_screen.dart';
import 'screens/property_units_screen.dart';
import 'screens/unit_images_screen.dart';
import 'services/catalog_service.dart';
import 'services/properties_service.dart';
import 'services/unit_photos_service.dart';
import 'services/units_service.dart';
import 'viewmodels/listing_actions_viewmodel.dart';
import 'viewmodels/listing_target_viewmodel.dart';
import 'viewmodels/property_viewmodel.dart';
import 'viewmodels/unit_list_viewmodel.dart';
import 'viewmodels/unit_photos_viewmodel.dart';

Widget? propertyExtrasPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyPropertyGallery => switch (arguments) {
    final ResourceArgs args when args.isValid => _gallery(args.id),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyPropertyUnits => switch (arguments) {
    final ResourceArgs args when args.isValid => _units(args.id),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyListingActions => switch (arguments) {
    final ListingActionsArgs args when args.isValid => _listingActions(args),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyUnitImages => switch (arguments) {
    final UnitImagesArgs args when args.isValid => _images(
      args.unitId,
      args.reference,
    ),
    final ResourceArgs args when args.isValid => _images(args.id, null),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

SingleChildWidget _access(String organization) => ChangeNotifierProvider(
  create: (c) =>
      AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
        ..load(),
);

Widget _gallery(String propertyId) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => UnitsService(c.read<ApiClient>())),
    Provider(create: (c) => UnitPhotosService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('galerie-$propertyId'),
      create: (c) => PropertyPhotosViewModel(
        c.read<UnitsService>(),
        c.read<UnitPhotosService>(),
        organization,
        propertyId,
      )..load(),
    ),
    _access(organization),
  ],
  child: const PropertyGalleryScreen(),
);

Widget _images(String unitId, String? reference) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => UnitPhotosService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('images-$unitId'),
      create: (c) =>
          UnitPhotosViewModel(c.read<UnitPhotosService>(), organization, unitId)
            ..load(),
    ),
    _access(organization),
  ],
  child: UnitImagesScreen(reference: reference),
);

Widget _units(String propertyId) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => UnitsService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('lots-bien-$propertyId'),
      create: (c) => UnitListViewModel(
        c.read<UnitsService>(),
        organization,
        propertyId: propertyId,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (c) => UnitsHomeViewModel(c.read<UnitsService>(), organization),
    ),
    _access(organization),
  ],
  child: const PropertyUnitsScreen(),
);

Widget _listingActions(ListingActionsArgs args) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => ListingsService(c.read<ApiClient>())),
    Provider(create: (c) => PropertiesService(c.read<ApiClient>())),
    Provider(create: (c) => CatalogService(c.read<ApiClient>())),
    Provider(create: (c) => UnitsService(c.read<ApiClient>())),
    if (args.listingId == null)
      ChangeNotifierProvider(
        key: ValueKey('cible-${args.unitId ?? args.propertyId}'),
        create: (c) => ListingTargetViewModel(
          c.read<UnitsService>(),
          c.read<ListingsService>(),
          organization,
          unitId: args.unitId,
          propertyId: args.propertyId,
        )..load(),
      ),
    if (args.listingId case final id?) ...[
      ChangeNotifierProvider(
        key: ValueKey('annonce-$id'),
        create: (c) =>
            ListingViewModel(c.read<ListingsService>(), organization, id)
              ..load(),
      ),
      ChangeNotifierProvider(
        create: (c) => ListingCapacityViewModel(
          c.read<ListingsService>(),
          organization,
          c.read<ListingViewModel>(),
        ),
      ),
    ],
    if (args.propertyId case final id?) ...[
      ChangeNotifierProvider(
        key: ValueKey('bien-annonce-$id'),
        create: (c) => PropertyViewModel(
          c.read<PropertiesService>(),
          c.read<CatalogService>(),
          organization,
          id,
        ),
      ),
      ChangeNotifierProvider(
        key: ValueKey('lots-annonce-$id'),
        create: (c) => UnitListViewModel(
          c.read<UnitsService>(),
          organization,
          propertyId: id,
        )..load(),
      ),
    ],
    _access(organization),
  ],
  child: ListingActionsScreen(args: args),
);
