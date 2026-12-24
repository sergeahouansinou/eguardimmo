import '../../../core/utils/json_reader.dart';
import 'listing_map_pin.dart';

/// Réponse de `GET /marketplace/listings/map` : au plus 60 épingles, le total
/// des biens publiés dans la zone filtrée et un drapeau de troncature.
class const MapPage({
  required final List<ListingMapPin> pins,
  required final int total,
  required final bool truncated,
}) {
  factory MapPage.fromBody(Object? body) {
    const where = '/marketplace/listings/map';
    final root = Json.object(body, where);
    final meta = Json.child(root, 'meta');
    return MapPage(
      pins: [
        for (final entry in Json.dataList(root, where))
          ?ListingMapPin.tryParse(Json.object(entry, 'annonce')),
      ],
      total: Json.integer(meta, 'total'),
      truncated: Json.boolean(meta, 'truncated'),
    );
  }

  static const empty = MapPage(pins: [], total: 0, truncated: false);

  ListingMapPin? pinFor(String? ref) {
    for (final pin in pins) {
      if (pin.ref == ref) return pin;
    }
    return null;
  }

  /// Villes des épingles affichées, les plus représentées d'abord.
  List<String> get cityNames {
    final counts = <String, int>{};
    for (final pin in pins) {
      final name = pin.listing.city?.name;
      if (name != null) counts[name] = (counts[name] ?? 0) + 1;
    }
    final names = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return names;
  }
}
