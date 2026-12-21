import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_error_screen.dart';
import '../../../../core/routes/route_pages.dart';
import '../../../../core/services/api_client.dart';
import '../../shared/agency_scope.dart';
import 'models/listing_form_args.dart';
import 'screens/listing_detail_screen.dart';
import 'screens/listing_form_screen.dart';
import 'screens/listings_home_screen.dart';
import 'services/listings_service.dart';
import 'viewmodels/listing_form_viewmodel.dart';
import 'viewmodels/listing_viewmodel.dart';
import 'viewmodels/listings_overview_viewmodel.dart';

Widget? listingsPage(String? name, Object? arguments) => switch (name) {
  RouteName.agencyListingsHome => agencyScope(
    providers: (context, organization) => [
      Provider(create: (c) => ListingsService(c.read<ApiClient>())),
      ChangeNotifierProvider(
        create: (c) =>
            ListingsOverviewViewModel(c.read<ListingsService>(), organization)
              ..load(),
      ),
    ],
    child: const ListingsHomeScreen(),
  ),
  RouteName.agencyListingItem => resourcePage(arguments, _listing),
  RouteName.agencyListingForm => switch (arguments) {
    final ListingFormArgs args => agencyScope(
      providers: (context, organization) => [
        Provider(create: (c) => ListingsService(c.read<ApiClient>())),
        ChangeNotifierProvider(
          create: (c) => ListingFormViewModel(
            c.read<ListingsService>(),
            organization,
            listing: args.listing,
          )..load(),
        ),
      ],
      child: ListingFormScreen(args: args),
    ),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

Widget _listing(String id) => agencyScope(
  providers: (context, organization) => [
    Provider(create: (c) => ListingsService(c.read<ApiClient>())),
    ChangeNotifierProvider(
      key: ValueKey(id),
      create: (c) =>
          ListingViewModel(c.read<ListingsService>(), organization, id)..load(),
    ),
  ],
  child: const ListingDetailScreen(),
);
