import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/listing.dart';
import '../home/home_style.dart';
import '../home/listing_link.dart';
import '../home/post_action.dart';
import 'detail_style.dart';

class const DetailTitleCard({super.key, required final ListingDetail listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = listing.summary;
    final address = summary.address;
    final favorites = summary.favoritesCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(
            summary.title,
            style: const TextStyle(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w700,
              color: HomeColors.text,
            ),
          ),
        ),
        if (address != null)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: ExcludeSemantics(
                  child: Icon(
                    HomeIcons.pin,
                    size: 14,
                    color: HomeColors.accent,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  address,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    color: HomeColors.muted,
                  ),
                ),
              ),
            ],
          ),
        Row(
          spacing: 6,
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _Badge(
                    label: summary.category.singular,
                    background: DetailColors.okTint,
                    foreground: DetailColors.okText,
                  ),
                  _Badge(
                    label: summary.kind.label,
                    background: DetailColors.neutralTint,
                    foreground: DetailColors.neutralText,
                  ),
                ],
              ),
            ),
            if (favorites != null)
              Semantics(
                label: '$favorites favori${favorites > 1 ? 's' : ''}',
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    const Icon(
                      HomeIcons.heart,
                      size: 16,
                      color: HomeColors.muted,
                    ),
                    Text(
                      '$favorites',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        color: HomeColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class const _Badge({
  required final String label,
  required final Color background,
  required final Color foreground,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
        ),
      ),
    );
  }
}

/// Repères en quatre cases séparées par un filet : pièces, personnes,
/// surface, annulation.
class const DetailFacts({super.key, required final ListingDetail listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = listing.summary;
    final cells = [
      if (summary.rooms != null)
        _Fact(
          icon: HomeIcons.rooms,
          value: '${summary.rooms}',
          caption: summary.rooms! > 1 ? 'Pièces' : 'Pièce',
        ),
      _Fact(
        icon: HomeIcons.capacity,
        value: '${summary.capacity}',
        caption: summary.capacity > 1 ? 'Personnes' : 'Personne',
      ),
      if (summary.areaM2 != null)
        _Fact(
          icon: HomeIcons.area,
          value: '${summary.areaM2} m²',
          caption: 'Surface',
        ),
      _Fact(
        icon: DetailIcons.cancellation,
        value: listing.cancellationPolicy.label,
        caption: 'Annulation',
      ),
    ];
    return ColoredBox(
      color: HomeColors.line,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 1,
          children: [for (final cell in cells) Expanded(child: cell)],
        ),
      ),
    );
  }
}

class const _Fact({
  required final IconData icon,
  required final String value,
  required final String caption,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$caption : $value',
      excludeSemantics: true,
      child: ColoredBox(
        color: HomeColors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              Icon(icon, size: 18, color: HomeColors.accent),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 24 / 18,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  caption,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 14 / 11,
                    color: HomeColors.muted,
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

/// Prix en grand, partage à droite.
class const DetailPriceRow({super.key, required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final price = Formatters.moneyCompact(
      listing.price.minor,
      currency: listing.price.currency,
    );
    return Row(
      spacing: 8,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: price,
                      style: const TextStyle(
                        fontSize: 22,
                        height: 28 / 22,
                        fontWeight: FontWeight.w700,
                        color: HomeColors.text,
                      ),
                    ),
                    TextSpan(
                      text: ' ${listing.priceUnit.short}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: HomeColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: HomeColors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: DetailColors.border),
          ),
          child: PostAction(
            icon: HomeIcons.share,
            label: 'Partager l’annonce',
            semanticLabel: 'Partager l’annonce',
            color: HomeColors.accentDark,
            onTap: () => copyListingLink(context, listing),
          ),
        ),
      ],
    );
  }
}
