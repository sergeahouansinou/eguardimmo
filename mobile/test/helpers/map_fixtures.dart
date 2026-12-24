import 'fixtures.dart';

/// Réponses de `GET /marketplace/listings/map` et `GET /marketplace/places`
/// telles que les rendent ListingCardResource (avec `location`, `host.agency_ref`
/// et `cover_url`) et PlaceResource (avec `region`, `latitude`, `longitude`).
abstract final class MapFixtures() {
  static const agencyRef = 'hm4k7p2x9wqn';
  static const studioRef = 'k3m7q9x2v8nb';
  static const villaRef = 't4w6y8z2c5hd';
  static const flatRef = 'p6r8s3v5x7zk';

  static Map<String, Object?> pin({
    String ref = studioRef,
    String title = 'Studio meublé, quartier Mont-Mesly',
    String category = 'studio',
    String kind = 'long_term',
    int priceMinor = 69000,
    double? lat = 48.8566,
    double? lng = 2.3522,
    String cityName = 'Créteil',
    String neighbourhood = 'Mont-Mesly',
    String? hostName = 'Sages Immobilier',
    String? agency = agencyRef,
    String? coverUrl,
    int? rooms = 1,
    int capacity = 2,
    int? areaM2 = 24,
  }) => Fixtures.listing(
    ref: ref,
    title: title,
    category: category,
    kind: kind,
    priceMinor: priceMinor,
    hostName: hostName,
    city: {'slug': 'creteil', 'name': cityName, 'postal_code': '94000'},
    extra: {
      'neighbourhood': neighbourhood,
      'rooms': rooms,
      'capacity': capacity,
      'area_m2': areaM2,
      'location': lat == null ? null : {'lat': lat, 'lng': lng},
      'host': {'name': hostName, 'agency_ref': agency},
      'favorited_at': null,
      'cover_url': coverUrl,
    },
  );

  static Map<String, Object?> page(
    List<Map<String, Object?>> pins, {
    int? total,
    bool truncated = false,
  }) => {
    'data': pins,
    'meta': {'total': total ?? pins.length, 'truncated': truncated},
  };

  static Map<String, Object?> place({
    String slug = 'limeil-brevannes',
    String name = 'Limeil-Brévannes',
    String postalCode = '94450',
    String? region = 'Val-de-Marne',
    double latitude = 48.7432,
    double longitude = 2.4943,
  }) => {
    'slug': slug,
    'name': name,
    'postal_code': postalCode,
    'country': 'FR',
    'region': region,
    'latitude': latitude,
    'longitude': longitude,
  };

  static Map<String, Object?> threePins() => page([
    pin(),
    pin(
      ref: villaRef,
      title: 'Villa avec jardin et garage',
      category: 'house',
      priceMinor: 145000,
      lat: 48.8700,
      lng: 2.3300,
      cityName: 'Limeil-Brévannes',
      neighbourhood: 'Le Bois-Matar',
      hostName: 'Agence Mandat Sud',
      rooms: 4,
      capacity: 8,
      areaM2: 140,
    ),
    pin(
      ref: flatRef,
      title: 'Loft avec terrasse',
      category: 'apartment',
      kind: 'short_stay',
      priceMinor: 9800,
      lat: 48.8420,
      lng: 2.3700,
      neighbourhood: 'Village',
      rooms: 1,
      capacity: 3,
      areaM2: 58,
    ),
  ]);
}
