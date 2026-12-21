import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/formatters.dart';
import '../../models/listing.dart';
import '../../viewmodels/favorites_viewmodel.dart';
import '../favorite_button.dart';
import 'home_style.dart';
import 'listing_link.dart';
import 'listing_placeholder.dart';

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
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 8,
        left: HomeLayout.screenInset,
        right: HomeLayout.screenInset,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              HomeLayout.screenInset,
              10,
              HomeLayout.screenInset,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                _Author(listing: listing),
                _Tappable(
                  onTap: () => _open(context),
                  child: Text(
                    listing.title,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      color: HomeColors.text,
                    ),
                  ),
                ),
                Text(
                  listing.tags.join(' '),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 20 / 12,
                    color: HomeColors.accentDark,
                  ),
                ),
                _Mosaic(
                  label: 'Voir ${listing.title}',
                  onTap: () => _open(context),
                ),
                _Price(listing: listing),
                _Facts(listing: listing),
              ],
            ),
          ),
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: Color(0xFFDFE6E7))),
            ),
            child: Row(
              children: [
                _Action(
                  icon: favorite ? HomeIcons.heartFilled : HomeIcons.heart,
                  label: 'J’aime',
                  semanticLabel: favorite
                      ? 'Retirer des favoris : ${listing.title}'
                      : 'Ajouter aux favoris : ${listing.title}',
                  selected: favorite,
                  color: favorite ? HomeColors.error : HomeColors.text2,
                  onTap: () => toggleListingFavorite(context, listing.ref),
                ),
                _Action(
                  icon: HomeIcons.details,
                  label: 'Voir les détails',
                  semanticLabel: 'Voir les détails : ${listing.title}',
                  onTap: () => _open(context),
                ),
                _Action(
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
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
                if (place != null)
                  Row(
                    spacing: 4,
                    children: [
                      const Icon(
                        HomeIcons.pin,
                        size: 12,
                        color: HomeColors.muted,
                      ),
                      Expanded(
                        child: Text(
                          place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 14 / 11,
                            color: HomeColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _Mosaic({
  required final String label,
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
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: const SizedBox(
            height: 190,
            child: Row(
              spacing: 3,
              children: [
                Expanded(flex: 2, child: ListingPlaceholder()),
                Expanded(
                  child: Column(
                    spacing: 3,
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
            style: const TextStyle(
              fontSize: 16,
              height: 20 / 16,
              fontWeight: FontWeight.w600,
              color: HomeColors.text,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          TextSpan(
            text: ' ${listing.priceUnit.short}',
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: HomeColors.muted,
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
      spacing: 6,
      runSpacing: 4,
      children: [
        if (listing.rooms != null)
          _Fact(
            icon: HomeIcons.rooms,
            text: '${listing.rooms}',
            semantics:
                '${listing.rooms} chambre${listing.rooms! > 1 ? 's' : ''}',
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(icon, size: 13, color: HomeColors.text2),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 11,
                  height: 20 / 11,
                  color: HomeColors.text2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _Action({
  required final IconData icon,
  required final String label,
  required final String semanticLabel,
  required final VoidCallback onTap,
  final bool selected = false,
  final Color color = HomeColors.text2,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: semanticLabel,
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: HomeLayout.tapTarget,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(icon, size: 18, color: color),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 20 / 13,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
