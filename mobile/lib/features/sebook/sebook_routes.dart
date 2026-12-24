import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../core/routes/app_routes.dart';
import '../../core/routes/route_args.dart';
import '../../core/routes/route_error_screen.dart';
import 'models/listing_requests.dart';
import 'screens/agencies_screen.dart';
import 'screens/agency_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/listing_photos_screen.dart';
import 'screens/listing_screen.dart';
import 'screens/listings_screen.dart';
import 'screens/map_screen.dart';
import 'screens/place_search_screen.dart';
import 'screens/reviews_screen.dart';
import 'screens/stays_screen.dart';
import 'screens/videos_screen.dart';
import 'services/agencies_service.dart';
import 'services/marketplace_service.dart';
import 'viewmodels/agencies_viewmodel.dart';
import 'viewmodels/agency_detail_viewmodel.dart';
import 'viewmodels/favorites_list_viewmodel.dart';
import 'viewmodels/favorites_viewmodel.dart';
import 'viewmodels/listing_detail_viewmodel.dart';
import 'viewmodels/place_search_viewmodel.dart';
import 'viewmodels/reviews_viewmodel.dart';

Widget exploreTab() => const ExploreScreen();

Widget listingsTab() => const ListingsScreen();

Widget videosTab() => const VideosScreen();

Widget mapTab() => const MapScreen();

Widget staysTab() => const StaysScreen();

Widget? sebookPage(String? name, Object? arguments) => switch (name) {
  RouteName.listing => switch (arguments) {
    final ListingArgs args when args.isValid => _listing(args.ref),
    _ => const RouteErrorScreen(),
  },
  RouteName.listingPhotos => switch (arguments) {
    ItemArgs<ListingPhotosRequest>(:final item) => ListingPhotosScreen(
      request: item,
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.listingReviews || RouteName.agencyReviews => switch (arguments) {
    ItemArgs<ListingReviewsRequest>(:final item) => ChangeNotifierProvider(
      key: ValueKey('${item.agency ? 'agence' : 'annonce'}-${item.ref}'),
      create: (context) => ReviewsViewModel(
        context.read<MarketplaceService>(),
        item.ref,
        agency: item.agency,
      )..load(),
      child: ReviewsScreen(request: item),
    ),
    _ => const RouteErrorScreen(),
  },
  RouteName.placeSearch => ChangeNotifierProvider(
    create: (context) =>
        PlaceSearchViewModel(context.read<MarketplaceService>()),
    child: const PlaceSearchScreen(),
  ),
  RouteName.favorites => ChangeNotifierProvider(
    create: (context) => FavoritesListViewModel(
      context.read<MarketplaceService>(),
      context.read<FavoritesViewModel>(),
    )..load(),
    child: const FavoritesScreen(),
  ),
  RouteName.agencies => ChangeNotifierProvider(
    create: (context) =>
        AgenciesViewModel(context.read<AgenciesService>())..load(),
    child: const AgenciesScreen(),
  ),
  RouteName.agency => switch (arguments) {
    final AgencyArgs args when args.isValid => _agency(args.ref),
    _ => const RouteErrorScreen(),
  },
  _ => null,
};

Widget _agency(String ref) => ChangeNotifierProvider(
  key: ValueKey(ref),
  create: (context) =>
      AgencyDetailViewModel(context.read<AgenciesService>(), ref)..load(),
  child: const AgencyScreen(),
);

Widget _listing(String ref) => ChangeNotifierProvider(
  key: ValueKey(ref),
  create: (context) =>
      ListingDetailViewModel(context.read<MarketplaceService>(), ref)..load(),
  child: const ListingScreen(),
);
