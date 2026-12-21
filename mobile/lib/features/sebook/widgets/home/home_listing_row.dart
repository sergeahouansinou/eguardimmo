import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../models/listing.dart';
import '../../viewmodels/favorites_viewmodel.dart';
import '../favorite_button.dart';
import '../visit_sheet.dart';
import 'home_style.dart';
import 'listing_link.dart';
import 'listing_placeholder.dart';
import 'post_action.dart';

/// Annonce en liste compacte (onglet Annonces) : vignette, prix, titre,
/// repères et actions.
class const HomeListingRow({super.key, required final ListingSummary listing})
    extends StatelessWidget {
  static const _newFor = Duration(days: 7);

  void _open(BuildContext context) => Navigator.pushNamed<Object?>(
    context,
    RouteName.listing,
    arguments: ListingArgs(listing.ref),
  );

  Future<void> _visit(BuildContext context) async {
    if (!await requireSignIn(context) || !context.mounted) return;
    await showVisitSheet(context, listingRef: listing.ref);
  }

  bool get _isNew {
    final at = listing.publishedAt;
    return at != null && DateTime.now().difference(at) < _newFor;
  }

  @override
  Widget build(BuildContext context) {
    final favorite = context.select<FavoritesViewModel, bool>(
      (favorites) => favorites.isFavorite(listing.ref),
    );
    final place = listing.place;
    final rest = [
      listing.category.singular,
      '${listing.capacity} pers.',
    ].join(' · ');
    return ColoredBox(
      color: PostColors.band,
      child: Padding(
        padding: const EdgeInsets.only(bottom: PostColors.gap),
        child: Container(
          decoration: const BoxDecoration(
            color: HomeColors.white,
            border: Border.symmetric(
              horizontal: BorderSide(color: PostColors.divider, width: .5),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(12, 10, 6, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Semantics(
                      button: true,
                      label: 'Voir ${listing.title}',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _open(context),
                        child: SizedBox.square(
                          dimension: 72,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              const ClipRRect(
                                borderRadius: BorderRadius.all(
                                  Radius.circular(8),
                                ),
                                child: ListingPlaceholder(),
                              ),
                              if (_isNew)
                                const Positioned(
                                  left: 6,
                                  top: 6,
                                  child: _NewBadge(),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text: Formatters.moneyCompact(
                                          listing.price.minor,
                                          currency: listing.price.currency,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 17,
                                          height: 22 / 17,
                                          fontWeight: FontWeight.w700,
                                          color: PostColors.text,
                                        ),
                                      ),
                                      TextSpan(
                                        text: ' ${listing.priceUnit.short}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          height: 18 / 13,
                                          color: PostColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _open(context),
                            child: Text(
                              listing.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 20 / 15,
                                color: PostColors.text,
                              ),
                            ),
                          ),
                          Text.rich(
                            TextSpan(
                              children: [
                                if (place != null) ...[
                                  const WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Padding(
                                      padding: EdgeInsets.only(right: 4),
                                      child: Icon(
                                        HomeIcons.pin,
                                        size: 13,
                                        color: PostColors.muted,
                                      ),
                                    ),
                                  ),
                                  TextSpan(text: '$place · '),
                                ],
                                TextSpan(text: rest),
                              ],
                            ),
                            style: const TextStyle(
                              fontSize: 13,
                              height: 18 / 13,
                              color: PostColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Row(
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
                    icon: HomeIcons.visit,
                    label: 'Visiter',
                    semanticLabel: 'Visiter : ${listing.title}',
                    onTap: () => _visit(context),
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
            ],
          ),
        ),
      ),
    );
  }
}

class const _NewBadge() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: HomeColors.accentDark,
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Text(
        'Nouveau',
        style: TextStyle(
          fontSize: 10,
          height: 14 / 10,
          fontWeight: FontWeight.w600,
          color: HomeColors.white,
        ),
      ),
    );
  }
}
