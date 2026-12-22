import 'package:flutter/material.dart';

import '../../../sebook/widgets/home/listing_placeholder.dart';

/// Vignette `.thumb` d'une annonce : photo de couverture quand l'API en livre
/// une, sinon la maison à feuille de la maquette.
class const HistoryThumb({
  super.key,
  required final double width,
  required final double height,
  final double radius = 12,
  final String? coverUrl,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final url = coverUrl;
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: url == null
            ? const ListingPlaceholder()
            : Image.network(
                url,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stack) =>
                    const ListingPlaceholder(),
              ),
      ),
    );
  }
}
