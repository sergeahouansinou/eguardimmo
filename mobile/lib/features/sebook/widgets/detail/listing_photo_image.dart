import 'package:flutter/material.dart';

import '../../models/review.dart';
import '../home/home_style.dart';
import '../home/listing_placeholder.dart';

/// Photo d'annonce chargée depuis l'API ; en cas d'échec, la vignette sans
/// photo remplace l'image au lieu d'un cadre vide.
class const ListingPhotoImage({
  super.key,
  required final ListingPhoto photo,
  final BoxFit fit = BoxFit.cover,
  final String? semanticLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Image.network(
      photo.url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      semanticLabel: semanticLabel,
      gaplessPlayback: true,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : ColoredBox(
              color: HomeColors.thumbBottom,
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
      errorBuilder: (context, error, stack) =>
          const ListingPlaceholder(iconFactor: .2),
    );
  }
}
