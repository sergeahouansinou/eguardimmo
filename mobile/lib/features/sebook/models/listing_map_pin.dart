import '../../../core/utils/json_reader.dart';
import 'listing.dart';

/// Carte d'annonce posée sur la carte : position approximative fournie par
/// l'API (jamais l'adresse exacte), agence proposante et photo de couverture.
class const ListingMapPin({
  required final ListingSummary listing,
  required final double latitude,
  required final double longitude,
  required final String? agencyRef,
  required final String? coverUrl,
}) {
  /// Renvoie null quand l'annonce n'a pas de position : elle n'a pas d'épingle.
  static ListingMapPin? tryParse(Map<String, Object?> json) {
    final location = Json.childOrNull(json, 'location');
    if (location == null) return null;
    final host = Json.child(json, 'host');
    return ListingMapPin(
      listing: ListingSummary.fromJson(json),
      latitude: _degrees(location, 'lat'),
      longitude: _degrees(location, 'lng'),
      agencyRef: Json.stringOrNull(host, 'agency_ref'),
      coverUrl: Json.stringOrNull(json, 'cover_url'),
    );
  }

  static double _degrees(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is num) return value.toDouble();
    throw FormatException('« $key » : nombre attendu');
  }

  String get ref => listing.ref;
}
