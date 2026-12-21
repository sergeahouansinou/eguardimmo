import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/app_routes.dart';
import '../../../core/routes/router_manager.dart';
import '../../../core/utils/formatters.dart';
import '../models/listing_requests.dart';
import '../models/review.dart';
import '../viewmodels/favorites_viewmodel.dart';
import '../widgets/detail/detail_style.dart';
import '../widgets/detail/listing_photo_image.dart';
import '../widgets/detail/photo_viewer_actions.dart';
import '../widgets/favorite_button.dart';
import '../widgets/home/listing_link.dart';

/// Visionneuse plein écran : balayage, zoom, J'aime, fiche et partage.
class const ListingPhotosScreen({
  super.key,
  required final ListingPhotosRequest request,
}) extends StatefulWidget {
  @override
  State<ListingPhotosScreen> createState() => _ListingPhotosScreenState();
}

class _ListingPhotosScreenState() extends State<ListingPhotosScreen> {
  late final PageController _pages = PageController(
    initialPage: widget.request.index,
  );
  late int _index = widget.request.index;
  bool _zoomed = false;

  List<ListingPhoto> get _photos => widget.request.listing.photos;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) {
    final last = _photos.length - 1;
    _pages.animateToPage(
      index < 0 ? last : (index > last ? 0 : index),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _details() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      RouterManager.go(navigator, RouteName.explore);
    }
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.request.listing.summary;
    final photos = _photos;
    final favorite = context.select<FavoritesViewModel, bool>(
      (favorites) => favorites.isFavorite(summary.ref),
    );
    final subtitle = [
      ?summary.place,
      '${Formatters.moneyCompact(summary.price.minor, currency: summary.price.currency)} '
          '${summary.priceUnit.short}',
    ].join(' · ');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ViewerButton(
                      icon: ReviewIcons.close,
                      label: 'Fermer la visionneuse',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x99000000),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_index + 1} / ${photos.length}',
                          style: const TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    ViewerButton(
                      icon: _zoomed ? ReviewIcons.close : ReviewIcons.zoom,
                      label: _zoomed ? 'Réduire' : 'Zoom',
                      onTap: () => setState(() => _zoomed = !_zoomed),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  itemCount: photos.length,
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  onPageChanged: (index) => setState(() {
                    _index = index;
                    _zoomed = false;
                  }),
                  itemBuilder: (context, index) => ZoomablePhoto(
                    key: ValueKey(photos[index].id),
                    zoomed: _zoomed && index == _index,
                    onZoomChanged: (zoomed) {
                      if (index == _index && zoomed != _zoomed) {
                        setState(() => _zoomed = zoomed);
                      }
                    },
                    child: ListingPhotoImage(
                      photo: photos[index],
                      fit: BoxFit.contain,
                      semanticLabel:
                          'Photo ${index + 1} sur ${photos.length} : ${summary.title}',
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 18 / 13,
                        color: Color(0xB3FFFFFF),
                      ),
                    ),
                  ],
                ),
              ),
              ViewerDots(count: photos.length, current: _index, onPick: _go),
              ViewerActions(
                favorite: favorite,
                onFavorite: () => toggleListingFavorite(context, summary.ref),
                onDetails: _details,
                onShare: () => copyListingLink(context, summary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
