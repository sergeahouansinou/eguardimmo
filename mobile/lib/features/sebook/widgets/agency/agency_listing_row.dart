import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../models/listing.dart';
import '../../models/listing_enums.dart';
import '../home/home_style.dart';
import '../home/listing_placeholder.dart';
import '../public/public_controls.dart';
import '../public/public_listing_format.dart';
import '../public/public_style.dart';

/// Annonce d'une agence (`.al2`) : vignette de 88 px, titre, ville, durée et
/// catégorie, prix calé en bas.
class const AgencyListingRow({super.key, required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = publicPlaceName(listing);
    final longTerm = listing.kind == ListingKind.longTerm;
    return Semantics(
      button: true,
      label:
          '${listing.title}, $place, ${listing.kind.label}, '
          '${listing.category.singular}, ${publicPrice(listing)} '
          '${publicPriceUnit(listing)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => Navigator.pushNamed<Object?>(
          context,
          RouteName.listing,
          arguments: ListingArgs(listing.ref),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: IntrinsicHeight(
            child: Row(
              spacing: 12,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox.square(
                  dimension: 88,
                  child: ListingPlaceholder(radius: 10),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 3,
                    children: [
                      Text(
                        listing.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PublicText.body,
                      ),
                      if (place.isNotEmpty)
                        Row(
                          spacing: 3,
                          children: [
                            const Icon(
                              PublicIcons.pin,
                              size: 13,
                              color: HomeColors.muted,
                            ),
                            Expanded(
                              child: Text(
                                place,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: PublicText.caption,
                              ),
                            ),
                          ],
                        ),
                      Row(
                        spacing: 6,
                        children: [
                          Flexible(
                            child: PublicBadge(
                              text: listing.kind.label,
                              color: longTerm
                                  ? PublicColors.ok
                                  : HomeColors.accentDark,
                            ),
                          ),
                          Flexible(
                            child: PublicBadge(
                              text: listing.category.singular,
                              color: HomeColors.muted,
                              separated: true,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: publicPrice(listing)),
                            TextSpan(
                              text: ' ${publicPriceUnit(listing)}',
                              style: PublicText.caption,
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: PublicText.price,
                      ),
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
