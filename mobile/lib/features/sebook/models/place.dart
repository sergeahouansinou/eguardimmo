import '../../../core/utils/json_reader.dart';

class const Place({
  required final String slug,
  required final String name,
  required final String? postalCode,
  required final String country,
  final String? region,
  final double? latitude,
  final double? longitude,
}) {
  static const _countryNames = {
    'FR': 'France',
    'BJ': 'Bénin',
    'BE': 'Belgique',
    'CH': 'Suisse',
    'LU': 'Luxembourg',
    'MC': 'Monaco',
    'CI': 'Côte d’Ivoire',
    'SN': 'Sénégal',
    'TG': 'Togo',
    'CM': 'Cameroun',
  };

  /// `GET /marketplace/places?q=` : `{slug, name, postal_code, country,
  /// region, latitude, longitude}` ; le slug sert de filtre `place`.
  factory Place.fromJson(Map<String, Object?> json) => Place(
    slug: Json.string(json, 'slug'),
    name: Json.string(json, 'name'),
    postalCode: Json.stringOrNull(json, 'postal_code'),
    country: Json.string(json, 'country'),
    region: Json.stringOrNull(json, 'region'),
    latitude: _degrees(json, 'latitude'),
    longitude: _degrees(json, 'longitude'),
  );

  static double? _degrees(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is num) return value.toDouble();
    throw FormatException('« $key » : nombre ou null attendu');
  }

  String get label => postalCode == null ? name : '$name ($postalCode)';

  bool get hasCoordinates => latitude != null && longitude != null;

  String get countryName => _countryNames[country.toUpperCase()] ?? country;

  /// « 94450 · Val-de-Marne · France » : les éléments absents sont omis.
  String get subtitle => [?postalCode, ?region, countryName].join(' · ');
}
