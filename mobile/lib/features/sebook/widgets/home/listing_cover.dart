import 'package:flutter/material.dart';

import 'listing_placeholder.dart';

/// Photo de couverture d'une annonce ; la vignette sans photo s'affiche en
/// son absence, pendant le chargement et en cas d'échec.
class const ListingCover({
  super.key,
  required final String? url,
  final double radius = 0,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final placeholder = ListingPlaceholder(radius: radius);
    if (url == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.network(
        url!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
        errorBuilder: (context, error, stack) => placeholder,
      ),
    );
  }
}
