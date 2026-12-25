import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/widgets/require_sign_in.dart';
import '../../models/listing.dart';
import '../../models/listing_enums.dart';
import '../../models/listing_map_pin.dart';
import '../../viewmodels/favorites_viewmodel.dart';
import '../home/home_style.dart';
import '../home/home_toast.dart';
import '../home/listing_placeholder.dart';
import 'map_style.dart';

/// Aperçu du bien sélectionné : panneau bas détaché, au-dessus de la carte.
class const ListingPreviewPanel({
  super.key,
  required final ListingMapPin pin,
  required final VoidCallback onClose,
  required final VoidCallback onOpenListing,
  required final VoidCallback? onOpenAgency,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final listing = pin.listing;
    return Positioned.fill(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          builder: (context, value, child) => Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 24 * (1 - value)),
              child: child,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(MapLayout.panelInset),
            child: Semantics(
              container: true,
              label: 'Aperçu du bien',
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: HomeColors.card,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2E14202A),
                      blurRadius: 28,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      _Handle(onClose: onClose),
                      _Heading(pin: pin),
                      _PriceRow(listing: listing),
                      if (listing.hostName != null)
                        _HostLink(name: listing.hostName!, onTap: onOpenAgency),
                      _DetailsButton(onTap: onOpenListing),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _Handle({required final VoidCallback onClose})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      button: true,
      label: 'Fermer l’aperçu',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        child: SizedBox(
          width: 64,
          height: 28,
          child: Center(
            child: SizedBox(
              width: 40,
              height: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: MapColors.handle,
                  borderRadius: const BorderRadius.all(Radius.circular(2)),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class const _Heading({required final ListingMapPin pin})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final listing = pin.listing;
    final place = listing.place;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        _Thumbnail(coverUrl: pin.coverUrl),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                listing.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.text,
                ),
              ),
              if (place != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    spacing: 3,
                    children: [
                      Icon(HomeIcons.pin, size: 13, color: HomeColors.muted),
                      Expanded(
                        child: Text(
                          place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 16 / 12,
                            color: HomeColors.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: _Badges(listing: listing),
              ),
            ],
          ),
        ),
        Transform.translate(
          offset: const Offset(6, -4),
          child: _FavoriteButton(listing: listing),
        ),
      ],
    );
  }
}

class const _Thumbnail({required final String? coverUrl})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const placeholder = ListingPlaceholder(radius: 12);
    return SizedBox.square(
      dimension: 88,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: coverUrl == null
            ? placeholder
            : Image.network(
                coverUrl!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : placeholder,
                errorBuilder: (context, error, stack) => placeholder,
              ),
      ),
    );
  }
}

class const _Badges({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final longTerm = listing.kind == ListingKind.longTerm;
    const base = TextStyle(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
    );
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(
            text: listing.kind.label,
            style: TextStyle(
              color: longTerm
                  ? EgBrightness.pick(
                      const Color(0xFF067647),
                      EgTokens.darkSuccessBorder,
                    )
                  : HomeColors.accentDark,
            ),
          ),
          TextSpan(
            text: '  ·  ',
            style: TextStyle(color: MapColors.separator),
          ),
          TextSpan(
            text: listing.category.singular,
            style: TextStyle(color: HomeColors.muted),
          ),
        ],
      ),
    );
  }
}

class const _FavoriteButton({required final ListingSummary listing})
    extends StatelessWidget {
  Future<void> _toggle(BuildContext context) async {
    final favorites = context.read<FavoritesViewModel>();
    if (!await requireSignIn(context)) return;
    if (favorites.state.dataOrNull == null) await favorites.load();
    final wasFavorite = favorites.isFavorite(listing.ref);
    final failure = await favorites.toggle(listing.ref);
    if (!context.mounted) return;
    showHomeToast(
      context,
      failure ?? (wasFavorite ? 'Retiré des favoris' : 'Ajouté aux favoris'),
      warning: failure != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final favorite = context.select<FavoritesViewModel, bool>(
      (favorites) => favorites.isFavorite(listing.ref),
    );
    final label = favorite ? 'Retirer des favoris' : 'Ajouter aux favoris';
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        toggled: favorite,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _toggle(context),
          child: SizedBox.square(
            dimension: 40,
            child: Icon(
              favorite ? HomeIcons.heartFilled : HomeIcons.heart,
              size: 24,
              color: favorite ? HomeColors.error : HomeColors.text2,
            ),
          ),
        ),
      ),
    );
  }
}

class const _PriceRow({required final ListingSummary listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final unit = listing.priceUnit == PriceUnit.night ? '/ nuit' : '/ mois';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: Formatters.moneyCompact(
                    listing.price.minor,
                    currency: listing.price.currency,
                  ),
                  style: TextStyle(
                    fontSize: 17,
                    height: 22 / 17,
                    fontWeight: FontWeight.w600,
                    color: HomeColors.text,
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    color: HomeColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 4,
            children: [
              if (listing.rooms != null)
                _Meta(HomeIcons.rooms, '${listing.rooms}', 'pièces'),
              _Meta(HomeIcons.capacity, '${listing.capacity}', 'personnes'),
              if (listing.areaM2 != null)
                _Meta(HomeIcons.area, '${listing.areaM2} m²', 'surface'),
            ],
          ),
        ),
      ],
    );
  }
}

class const _Meta(
  final IconData icon,
  final String text,
  final String description,
) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$text $description',
    excludeSemantics: true,
    child: Container(
      constraints: const BoxConstraints(minHeight: 22),
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 13, color: HomeColors.text2),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11,
                height: 14 / 11,
                color: HomeColors.text2,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class const _HostLink({
  required final String name,
  required final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: Row(
        spacing: 6,
        children: [
          Icon(MapIcons.agency, size: 15, color: HomeColors.accent),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'Proposé par '),
                  TextSpan(
                    text: name,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: HomeColors.text,
                    ),
                  ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: HomeColors.muted,
              ),
            ),
          ),
          if (onTap != null)
            Icon(HomeIcons.chevron, size: 13, color: HomeColors.muted),
        ],
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      button: true,
      label: 'Proposé par $name, voir l’agence',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: row,
      ),
    );
  }
}

class const _DetailsButton({required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Voir les détails',
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: HomeColors.accentFill,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Flexible(
              child: Text(
                'Voir les détails',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.onAccent,
                ),
              ),
            ),
            Icon(MapIcons.next, size: 16, color: HomeColors.onAccent),
          ],
        ),
      ),
    ),
  );
}
