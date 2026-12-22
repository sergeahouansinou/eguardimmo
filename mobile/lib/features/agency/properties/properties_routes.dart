import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../../core/display/list_display_controller.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/route_error_screen.dart';
import '../../../core/services/api_client.dart';
import '../models/portfolio.dart';
import '../services/agency_access_service.dart';
import '../shared/agency_scope.dart';
import '../shared/lookup_service.dart';
import '../viewmodels/agency_access_viewmodels.dart';
import '../visits/listings/services/listings_service.dart';
import 'display/property_display_specs.dart';
import 'models/drafts.dart';
import 'models/property_wizard_args.dart';
import 'screens/properties_home_screen.dart';
import 'screens/property_form_screen.dart';
import 'screens/property_screen.dart';
import 'screens/property_type_screen.dart';
import 'screens/property_wizard_screen.dart';
import 'screens/unit_form_screen.dart';
import 'screens/unit_screen.dart';
import 'services/catalog_service.dart';
import 'services/listing_photos_service.dart';
import 'services/ownerships_service.dart';
import 'services/properties_service.dart';
import 'services/unit_photos_service.dart';
import 'services/units_service.dart';
import 'viewmodels/properties_home_viewmodel.dart';
import 'viewmodels/properties_list_viewmodel.dart';
import 'viewmodels/property_form_viewmodel.dart';
import 'viewmodels/property_viewmodel.dart';
import 'viewmodels/property_wizard_viewmodel.dart';
import 'viewmodels/unit_form_viewmodel.dart';
import 'viewmodels/unit_list_viewmodel.dart';
import 'viewmodels/unit_photos_viewmodel.dart';
import 'viewmodels/unit_viewmodel.dart';

Widget? propertiesPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyPropertiesHome => _home(),
  RouteName.agencyPropertyType => const PropertyTypeScreen(),
  RouteName.agencyPropertyWizard => switch (arguments) {
    null => _wizard(const PropertyWizardArgs()),
    final PropertyWizardArgs args when args.isValid => _wizard(args),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyProperty => switch (arguments) {
    final ItemArgs<AgencyProperty> args
        when ResourceArgs(args.item.id).isValid =>
      _property(args.item.id, 0),
    final ResourceArgs args when args.isValid => _property(args.id, args.tab),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyPropertyForm => switch (arguments) {
    null => _propertyForm(const PropertyFormArgs()),
    final PropertyFormArgs args when _valid(args.propertyId) => _propertyForm(
      args,
    ),
    final ResourceArgs args when args.isValid => _propertyForm(
      PropertyFormArgs(propertyId: args.id),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyUnit => switch (arguments) {
    final ResourceArgs args when args.isValid => _unit(args.id, args.tab),
    _ => const RouteErrorScreen(),
  },
  RouteName.agencyUnitForm => switch (arguments) {
    null => _unitForm(const UnitFormArgs()),
    final UnitFormArgs args when _validUnitForm(args) => _unitForm(args),
    final ResourceArgs args when args.isValid => _unitForm(
      UnitFormArgs(unitId: args.id),
    ),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

bool _valid(String? id) => id == null || ResourceArgs(id).isValid;

bool _validUnitForm(UnitFormArgs args) =>
    _valid(args.unitId) && _valid(args.propertyId) && _valid(args.parentUnitId);

SingleChildWidget _access(String organization) => ChangeNotifierProvider(
  create: (c) =>
      AgencyAccessViewModel(c.read<AgencyAccessService>(), organization)
        ..load(),
);

List<SingleChildWidget> _services() => [
  Provider(create: (c) => PropertiesService(c.read<ApiClient>())),
  Provider(create: (c) => UnitsService(c.read<ApiClient>())),
  Provider(create: (c) => UnitPhotosService(c.read<ApiClient>())),
  Provider(create: (c) => OwnershipsService(c.read<ApiClient>())),
  Provider(create: (c) => CatalogService(c.read<ApiClient>())),
  Provider(create: (c) => LookupService(c.read<ApiClient>())),
];

Widget _home() => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    ChangeNotifierProvider(
      create: (c) =>
          PropertiesListViewModel(c.read<PropertiesService>(), organization)
            ..load(),
    ),
    ChangeNotifierProvider(
      create: (c) =>
          UnitListViewModel(c.read<UnitsService>(), organization)..load(),
    ),
    ChangeNotifierProvider(create: (_) => PropertiesHomeViewModel()),
    _access(organization),
  ],
  child: const PropertiesHomeScreen(),
);

Widget _wizard(PropertyWizardArgs args) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    Provider(create: (c) => ListingsService(c.read<ApiClient>())),
    Provider(create: (c) => ListingPhotosService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey('assistant-${args.unitId ?? args.kind.name}'),
      create: (c) => PropertyWizardViewModel(
        c.read<PropertiesService>(),
        c.read<UnitsService>(),
        c.read<CatalogService>(),
        c.read<ListingsService>(),
        c.read<ListingPhotosService>(),
        organization,
        args,
      )..load(),
    ),
  ],
  child: const PropertyWizardScreen(),
);

Widget _property(String id, int tab) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    ChangeNotifierProvider(
      key: ValueKey('bien-$id'),
      create: (c) => PropertyViewModel(
        c.read<PropertiesService>(),
        c.read<CatalogService>(),
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider(
      key: ValueKey('contacts-$id'),
      create: (c) => PropertyContactsViewModel(
        c.read<PropertiesService>(),
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider(
      key: ValueKey('photos-$id'),
      create: (c) => PropertyPhotosViewModel(
        c.read<UnitsService>(),
        c.read<UnitPhotosService>(),
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider(
      key: ValueKey('lots-$id'),
      create: (c) => UnitListViewModel(
        c.read<UnitsService>(),
        organization,
        propertyId: id,
      )..load(),
    ),
    ChangeNotifierProvider(
      create: (_) =>
          ListDisplayController<UnitRow>(unitsDisplay('agence.bien.lots'))
            ..load(),
    ),
    _access(organization),
  ],
  child: PropertyScreen(initialTab: tab),
);

Widget _propertyForm(PropertyFormArgs args) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    ChangeNotifierProvider(
      create: (c) => PropertyFormViewModel(
        c.read<PropertiesService>(),
        c.read<CatalogService>(),
        organization,
        propertyId: args.propertyId,
      )..load(),
    ),
  ],
  child: PropertyFormScreen(defaultCountry: args.defaultCountry),
);

Widget _unit(String id, int tab) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    ChangeNotifierProvider(
      key: ValueKey('lot-$id'),
      create: (c) => UnitViewModel(
        c.read<UnitsService>(),
        c.read<CatalogService>(),
        organization,
        id,
      )..load(),
    ),
    ChangeNotifierProvider(
      key: ValueKey('annexes-$id'),
      create: (c) =>
          AnnexesViewModel(c.read<UnitsService>(), organization, id)..load(),
    ),
    ChangeNotifierProvider(
      key: ValueKey('proprietaires-$id'),
      create: (c) =>
          OwnershipsViewModel(c.read<OwnershipsService>(), organization, id)
            ..load(),
    ),
    ChangeNotifierProvider(
      key: ValueKey('photos-lot-$id'),
      create: (c) =>
          UnitPhotosViewModel(c.read<UnitPhotosService>(), organization, id)
            ..load(),
    ),
    _access(organization),
  ],
  child: UnitScreen(initialTab: tab),
);

Widget _unitForm(UnitFormArgs args) => agencyScope(
  providers: (context, organization) => [
    ..._services(),
    ChangeNotifierProvider(
      create: (c) => UnitFormViewModel(
        c.read<UnitsService>(),
        c.read<CatalogService>(),
        organization,
        unitId: args.unitId,
      )..load(),
    ),
  ],
  child: UnitFormScreen(args: args),
);
