import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/relative_time.dart';
import '../../models/listing.dart';
import '../../viewmodels/favorites_viewmodel.dart';
import '../favorite_button.dart';
import 'home_style.dart';
import 'listing_actions_sheet.dart';
import 'listing_cover.dart';
import 'listing_link.dart';
import 'listing_placeholder.dart';
import 'post_action.dart';

/// Une annonce du fil « Annonces récentes » : annonceur, titre, mots-clics,
/// mosaïque, prix, repères et trois actions.
class const HomeListingPost({super.key, required final ListingSummary listing})
    extends StatelessWidget {
  void _open(BuildContext context) => Navigator.pushNamed<Object?>(
    context,
    RouteName.listing,
    arguments: ListingArgs(listing.ref),
  );

  @override
  Widget build(BuildContext context) {
    final favorite = context.select<FavoritesViewModel, bool>(
      (favorites) => favorites.isFavorite(listing.ref),
    );
    return ColoredBox(
      color: PostColors.band,
      child: Padding(
        padding: const EdgeInsets.only(bottom: PostColors.gap),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: HomeColors.card,
            border: Border.symmetric(
              horizontal: BorderSide(color: PostColors.divider, width: .5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
                child: _Author(listing: listing),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 2,
                  children: [
                    _Tappable(
                      onTap: () => _open(context),
                      child: Text(
                        listing.title,
                        style: TextStyle(
                          fontSize: 15,
                          height: 20 / 15,
                          color: PostColors.text,
                        ),
                      ),
                    ),
                    Text(
                      listing.tags.join(' '),
                      style: TextStyle(
                        fontSize: 15,
                        height: 20 / 15,
                        color: HomeColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              _Mosaic(
                label: 'Voir ${listing.title}',
                coverUrl: listing.coverUrl,
                onTap: () => _open(context),
              ),
              _PriceLine(listing: listing, onTap: () => _open(context)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  spacing: 4,
                  children: [
                    PostAction(
                      icon: favorite ? HomeIcons.heartFilled : HomeIcons.heart,
                      label: 'J’aime',
                      semanticLabel: favorite
                          ? 'Retirer des favoris : ${listing.title}'
                          : 'Ajouter aux favoris : ${listing.title}',
                      selected: favorite,
                      count: listing.favoritesCount,
                      color: favorite ? HomeColors.error : PostColors.muted,
                      onTap: () => toggleListingFavorite(context, listing.ref),
                    ),
                    PostAction(
                      icon: HomeIcons.details,
                      label: 'Voir les détails',
                      semanticLabel: 'Voir les détails : ${listing.title}',
                      onTap: () => _open(context),
                    ),
                    const Spacer(),
                    PostAction(
                      icon: HomeIcons.share,
                      label: 'Partager',
                      semanticLabel: 'Copier le lien : ${listing.title}',
                      onTap: () => copyListingLink(context, listing),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Tappable({
  required final VoidCallback onTap,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: child,
  );
}

class const _Author({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = listing.place;
    final published = listing.publishedAt;
    final ago = published == null
        ? null
        : RelativeTime.short(published, now: DateTime.now());
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(
        spacing: 10,
        children: [
          const SizedBox.square(
            dimension: 40,
            child: ClipOval(child: ListingPlaceholder(iconFactor: .46)),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.hostName ?? 'Annonceur SeBook',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w600,
                    color: PostColors.text,
                  ),
                ),
                if (ago != null || place != null)
                  Row(
                    spacing: 4,
                    children: [
                      if (ago != null)
                        Text(
                          place == null ? ago : '$ago ·',
                          style: _subtitleStyle,
                        ),
                      if (place != null) ...[
                        Icon(HomeIcons.pin, size: 12, color: HomeColors.muted),
                        Expanded(
                          child: Text(
                            place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _subtitleStyle,
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
          _MoreButton(listing: listing),
        ],
      ),
    );
  }

  static TextStyle get _subtitleStyle =>
      TextStyle(fontSize: 11, height: 14 / 11, color: HomeColors.muted);
}

class const _MoreButton({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Plus d’options : ${listing.title}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showListingActionsSheet(context, listing),
        child: SizedBox.square(
          dimension: HomeLayout.tapTarget,
          child: Icon(HomeIcons.more, size: 22, color: HomeColors.text2),
        ),
      ),
    );
  }
}

class const _Mosaic({
  required final String label,
  required final String? coverUrl,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 150,
          child: coverUrl != null
              ? ListingCover(url: coverUrl)
              : const Row(
                  spacing: 2,
                  children: [
                    Expanded(flex: 2, child: ListingPlaceholder()),
                    Expanded(
                      child: Column(
                        spacing: 2,
                        children: [
                          Expanded(child: ListingPlaceholder()),
                          Expanded(child: ListingPlaceholder()),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Ligne sous la photo : prix à gauche, repères à droite, un seul geste
/// pour ouvrir l'annonce.
class const _PriceLine({
  required final ListingSummary listing,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 2),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 2,
          children: [
            _Price(listing: listing),
            _Facts(listing: listing),
          ],
        ),
      ),
    );
  }
}

class const _Price({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: Formatters.moneyCompact(
              listing.price.minor,
              currency: listing.price.currency,
            ),
            style: TextStyle(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w700,
              color: PostColors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: ' ${listing.priceUnit.short}',
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              color: PostColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class const _Facts({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 2,
      children: [
        if (listing.rooms != null)
          _Fact(
            icon: HomeIcons.rooms,
            text: '${listing.rooms}',
            semantics: '${listing.rooms} pièce${listing.rooms! > 1 ? 's' : ''}',
          ),
        _Fact(
          icon: HomeIcons.capacity,
          text: '${listing.capacity}',
          semantics:
              '${listing.capacity} voyageur${listing.capacity > 1 ? 's' : ''}',
        ),
        if (listing.areaM2 != null)
          _Fact(
            icon: HomeIcons.area,
            text: '${listing.areaM2} m²',
            semantics: '${listing.areaM2} mètres carrés',
          ),
      ],
    );
  }
}

class const _Fact({
  required final IconData icon,
  required final String text,
  required final String semantics,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: SizedBox(
        height: 22,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Icon(icon, size: 12, color: PostColors.muted),
            Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 18 / 12,
                color: PostColors.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
