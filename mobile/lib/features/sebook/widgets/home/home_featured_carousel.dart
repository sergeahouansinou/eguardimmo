import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/theme/brightness.dart';
import '../../models/listing.dart';
import '../../viewmodels/favorites_viewmodel.dart';
import '../favorite_button.dart';
import 'home_style.dart';
import 'listing_cover.dart';

/// Les annonces à la une : une carte à la fois, balayage ou points.
class const HomeFeaturedCarousel({
  super.key,
  required final List<ListingSummary> listings,
}) extends StatefulWidget {
  static const height = 180.0;

  @override
  State<HomeFeaturedCarousel> createState() => _HomeFeaturedCarouselState();
}

class _HomeFeaturedCarouselState() extends State<HomeFeaturedCarousel> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(HomeFeaturedCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page >= widget.listings.length && widget.listings.isNotEmpty) {
      _page = 0;
      _controller.jumpToPage(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final listings = widget.listings;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: HomeFeaturedCarousel.height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: listings.length,
              onPageChanged: (index) => setState(() => _page = index),
              itemBuilder: (context, index) =>
                  _FeaturedCard(listing: listings[index]),
            ),
            if (listings.length > 1)
              Positioned(
                right: 4,
                bottom: 0,
                child: Row(
                  children: [
                    for (var i = 0; i < listings.length; i++)
                      _Dot(
                        label: 'Annonce ${i + 1}',
                        active: i == _page,
                        onTap: () => _controller.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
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

class const _FeaturedCard({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = listing.place;
    final favorite = context.select<FavoritesViewModel, bool>(
      (favorites) => favorites.isFavorite(listing.ref),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          button: true,
          label: place == null ? listing.title : '${listing.title}, $place',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.pushNamed<Object?>(
              context,
              RouteName.listing,
              arguments: ListingArgs(listing.ref),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ListingCover(url: listing.coverUrl),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _Cover(title: listing.title, place: place),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Tooltip(
            message: favorite
                ? 'Retirer des favoris : ${listing.title}'
                : 'Ajouter aux favoris : ${listing.title}',
            child: Semantics(
              button: true,
              selected: favorite,
              excludeSemantics: true,
              label: favorite
                  ? 'Retirer des favoris : ${listing.title}'
                  : 'Ajouter aux favoris : ${listing.title}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => toggleListingFavorite(context, listing.ref),
                child: Container(
                  width: HomeLayout.tapTarget,
                  height: HomeLayout.tapTarget,
                  decoration: BoxDecoration(
                    color: EgBrightness.pick(
                      const Color(0xE0FFFFFF),
                      const Color(0xE01F1F1F),
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    favorite ? HomeIcons.heartFilled : HomeIcons.heart,
                    size: 20,
                    color: favorite ? HomeColors.error : HomeColors.text2,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class const _Cover({required final String title, required final String? place})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = this.place;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x0014202A), Color(0xCC14202A)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 36, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 2,
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: HomeColors.onAccent,
              ),
            ),
            if (place != null)
              Row(
                spacing: 4,
                children: [
                  const Icon(HomeIcons.pin, size: 13, color: HomeColors.pin),
                  Expanded(
                    child: Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 14 / 11,
                        color: Color(0xCCFFFFFF),
                      ),
                    ),
                  ),
                ],
              )
            else
              const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}

class const _Dot({
  required final String label,
  required final bool active,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 24,
          height: HomeLayout.tapTarget,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: active ? 16 : 6,
              height: 4,
              decoration: BoxDecoration(
                color: active ? HomeColors.accent : const Color(0x8CFFFFFF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
