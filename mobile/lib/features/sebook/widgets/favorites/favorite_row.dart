import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../../../core/routes/route_args.dart';
import '../../models/listing.dart';
import '../home/home_style.dart';
import '../home/listing_placeholder.dart';
import '../public/public_controls.dart';
import '../public/public_listing_format.dart';
import '../public/public_style.dart';

/// Favori de la liste (`.fv`) : photo de 96 px avec la durée en pastille,
/// catégorie, titre, ville, prix et cœur de retrait.
class const FavoriteRow({
  super.key,
  required final ListingSummary listing,
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = publicPlaceName(listing);
    return InkWell(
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
              SizedBox.square(
                dimension: 96,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const ListingPlaceholder(radius: 12),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: _KindBadge(label: listing.kind.label),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      listing.category.singular,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w600,
                        color: HomeColors.accentDark,
                      ),
                    ),
                    Text(
                      listing.title,
                      maxLines: 2,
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
              Transform.translate(
                offset: const Offset(6, -6),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: PublicIconButton(
                    icon: PublicIcons.heartFilled,
                    size: 24,
                    color: HomeColors.error,
                    label: 'Retirer ${listing.title} des favoris',
                    onTap: onRemove,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _KindBadge({required final String label}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: PublicColors.badgeOnPhoto,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: const TextStyle(
          fontSize: 10,
          height: 14 / 10,
          fontWeight: FontWeight.w600,
          color: HomeColors.text,
        ),
      ),
    );
  }
}
