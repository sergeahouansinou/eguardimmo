import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/route_args.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/widgets/async_body.dart';
import '../../auth/widgets/require_sign_in.dart';
import '../models/listing.dart';
import '../models/listing_requests.dart';
import '../viewmodels/listing_detail_viewmodel.dart';
import '../viewmodels/map_viewmodel.dart';
import '../widgets/detail/detail_dock.dart';
import '../widgets/detail/detail_hero.dart';
import '../widgets/detail/detail_sections.dart';
import '../widgets/detail/detail_summary.dart';
import '../widgets/detail/detail_top_bar.dart';
import '../widgets/home/home_style.dart';
import '../widgets/reserve_sheet.dart';
import '../widgets/review/detail_reviews.dart';
import '../widgets/visit_sheet.dart';

class const ListingScreen({super.key}) extends StatelessWidget {
  Future<void> _visit(BuildContext context, ListingDetail listing) async {
    if (!await requireSignIn(context) || !context.mounted) return;
    await showVisitSheet(context, listingRef: listing.summary.ref);
  }

  Future<void> _reserve(BuildContext context, ListingDetail listing) async {
    if (!await requireSignIn(context) || !context.mounted) return;
    await showReserveSheet(context, listing: listing);
  }

  void _back(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      RouterManager.go(navigator, RouteName.explore);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ListingDetailViewModel>();
    final listing = viewModel.state.dataOrNull;
    return Scaffold(
      backgroundColor: HomeColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            DetailTopBar(
              listing: listing?.summary,
              onBack: () => _back(context),
            ),
            Expanded(
              child: Stack(
                children: [
                  AsyncBody<ListingDetail>(
                    state: viewModel.state,
                    onRetry: viewModel.load,
                    builder: (context, listing) => _Content(listing: listing),
                  ),
                  if (listing != null)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: MediaQuery.paddingOf(context).bottom
                          .clamp(12, 24),
                      child: DetailDock(
                        listing: listing.summary,
                        onVisit: () => _visit(context, listing),
                        onReserve: () => _reserve(context, listing),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class const _Content({required final ListingDetail listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = listing.summary;
    final host = summary.hostName;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        DetailHero(
          listing: listing,
          onOpen: (index) => Navigator.pushNamed<Object?>(
            context,
            RouteName.listingPhotos,
            arguments: ItemArgs(
              ListingPhotosRequest(listing: listing, index: index),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            10,
            10,
            10,
            96 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              DetailTitleCard(listing: listing),
              DetailFacts(listing: listing),
              DetailPriceRow(listing: summary),
              if (host != null) DetailHost(name: host),
              if (summary.amenities.isNotEmpty)
                DetailAmenities(amenities: summary.amenities),
              DetailDescription(text: listing.description),
              DetailCharacteristics(listing: listing),
              DetailFinancials(listing: listing),
              DetailReviews(
                listingRef: summary.ref,
                listingTitle: summary.title,
              ),
              DetailLocation(
                address: summary.address,
                onMap: () {
                  if (summary.location case final spot?) {
                    context.read<MapViewModel>().showPlace(
                      spot.latitude,
                      spot.longitude,
                    );
                  }
                  RouterManager.go(Navigator.of(context), RouteName.map);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
