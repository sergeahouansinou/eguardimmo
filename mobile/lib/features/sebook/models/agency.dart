import '../../../core/utils/json_reader.dart';

/// Agence en liste (`AgencyCardResource`) : le téléphone et l'e-mail ne sont
/// indiqués que par leur présence.
class const AgencySummary({
  required final String ref,
  required final String name,
  required final String address,
  required final int listingsCount,
  required final bool hasPhone,
  required final bool hasEmail,
  required final bool verified,
}) {
  factory AgencySummary.fromJson(Map<String, Object?> json) => AgencySummary(
    ref: Json.string(json, 'ref'),
    name: Json.string(json, 'name'),
    address: Json.string(json, 'address'),
    listingsCount: Json.integer(json, 'listings_count'),
    hasPhone: Json.boolean(json, 'has_phone'),
    hasEmail: Json.boolean(json, 'has_email'),
    verified: Json.boolean(json, 'verified'),
  );

  String get listingsLabel =>
      listingsCount > 1 ? '$listingsCount annonces' : '$listingsCount annonce';
}

class const AgencyZone({
  required final String slug,
  required final String name,
  required final int count,
}) {
  factory AgencyZone.fromJson(Map<String, Object?> json) => AgencyZone(
    slug: Json.string(json, 'slug'),
    name: Json.string(json, 'name'),
    count: Json.integer(json, 'count'),
  );
}

class const AgencyRating({
  required final double average,
  required final int count,
}) {
  static AgencyRating? fromJsonOrNull(Map<String, Object?> json, String key) {
    final raw = Json.childOrNull(json, key);
    if (raw == null) return null;
    final average = raw['average'];
    if (average is! num) {
      throw const FormatException('« average » : nombre attendu');
    }
    return AgencyRating(
      average: average.toDouble(),
      count: Json.integer(raw, 'count'),
    );
  }
}

/// Fiche publique (`AgencyResource`) : téléphone et e-mail sont null tant que
/// l'agence ne les a pas rendus publics.
class const AgencyDetail({
  required final String ref,
  required final String name,
  required final String? legalName,
  required final String? siren,
  required final String? professionalCard,
  required final String address,
  required final String? postalCode,
  required final String? city,
  required final bool verified,
  required final DateTime? memberSince,
  required final String? phone,
  required final String? email,
  required final int listingsCount,
  required final int shortTermCount,
  required final int longTermCount,
  required final AgencyRating? rating,
}) {
  factory AgencyDetail.fromJson(Map<String, Object?> json) => AgencyDetail(
    ref: Json.string(json, 'ref'),
    name: Json.string(json, 'name'),
    legalName: Json.stringOrNull(json, 'legal_name'),
    siren: Json.stringOrNull(json, 'siren'),
    professionalCard: Json.stringOrNull(json, 'professional_card'),
    address: Json.string(json, 'address'),
    postalCode: Json.stringOrNull(json, 'postal_code'),
    city: Json.stringOrNull(json, 'city'),
    verified: Json.boolean(json, 'verified'),
    memberSince: json['member_since'] == null
        ? null
        : Json.day(json, 'member_since'),
    phone: Json.stringOrNull(json, 'phone'),
    email: Json.stringOrNull(json, 'email'),
    listingsCount: Json.integer(json, 'listings_count'),
    shortTermCount: Json.integer(json, 'short_term_count'),
    longTermCount: Json.integer(json, 'long_term_count'),
    rating: AgencyRating.fromJsonOrNull(json, 'rating'),
  );

  /// « 12 rue des Lilas, 94450 Limeil-Brévannes » : le serveur envoie
  /// « rue, ville » ; le code postal s'insère devant la ville.
  String get fullAddress {
    final town = city;
    final postal = postalCode;
    if (town == null || postal == null) return address;
    final suffix = ', $town';
    if (!address.endsWith(suffix)) return address;
    final street = address.substring(0, address.length - suffix.length);
    return '$street, $postal $town';
  }

  String? get formattedSiren {
    final digits = siren;
    if (digits == null || !RegExp(r'^\d{9}$').hasMatch(digits)) return digits;
    return '${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6)}';
  }

  bool get hasLegalInfo =>
      legalName != null || siren != null || professionalCard != null;
}

class const AgencyPage({
  required final List<AgencySummary> items,
  required final String? nextCursor,
}) {
  factory AgencyPage.fromBody(Object? body) {
    final root = Json.object(body, '/marketplace/agencies');
    return AgencyPage(
      items: [
        for (final entry in Json.dataList(root, '/marketplace/agencies'))
          AgencySummary.fromJson(Json.object(entry, 'agence')),
      ],
      nextCursor: Json.stringOrNull(Json.child(root, 'meta'), 'next_cursor'),
    );
  }

  bool get hasMore => nextCursor != null;
}
