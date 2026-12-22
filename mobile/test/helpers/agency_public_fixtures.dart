import 'fixtures.dart';

/// Réponses des routes publiques d'agences, calquées sur AgencyCardResource,
/// AgencyResource et AgencyZoneResource du backend.
abstract final class AgencyPublicFixtures() {
  static const ref = 'a7c9d2f4h6jk';
  static const otherRef = 'm3n5p7q9r2st';

  static Map<String, Object?> card({
    String ref = ref,
    String name = 'Agence Rhône Immo',
    String address = '12 rue des Lilas, Lyon',
    int listings = 3,
    bool hasPhone = true,
    bool hasEmail = true,
    bool verified = true,
  }) => {
    'ref': ref,
    'name': name,
    'address': address,
    'listings_count': listings,
    'has_phone': hasPhone,
    'has_email': hasEmail,
    'verified': verified,
  };

  static Map<String, Object?> cards(
    List<Map<String, Object?>> items, {
    String? next,
  }) => Fixtures.page(items, next: next);

  static Map<String, Object?> zone({
    String slug = 'lyon',
    String name = 'Lyon',
    int count = 4,
  }) => {'slug': slug, 'name': name, 'count': count};

  static Map<String, Object?> zones(List<Map<String, Object?>> items) => {
    'data': items,
  };

  static Map<String, Object?> detail({
    String ref = ref,
    String name = 'Agence Rhône Immo',
    String? legalName = 'Rhône Immo SAS',
    String? siren = '812345678',
    String? card = 'CPI 6901 2020 000 045 678',
    String address = '12 rue des Lilas, Lyon',
    String? postalCode = '69002',
    String? city = 'Lyon',
    bool verified = true,
    String? memberSince = '2024-03-04',
    String? phone = '+33 4 78 00 00 00',
    String? email = 'contact@rhone-immo.fr',
    int listings = 3,
    int shortTerm = 2,
    int longTerm = 1,
    Map<String, Object?>? rating = const {'average': 4.6, 'count': 18},
  }) => {
    'data': {
      'ref': ref,
      'name': name,
      'legal_name': legalName,
      'siren': siren,
      'professional_card': card,
      'address': address,
      'postal_code': postalCode,
      'city': city,
      'verified': verified,
      'member_since': memberSince,
      'phone': phone,
      'email': email,
      'listings_count': listings,
      'short_term_count': shortTerm,
      'long_term_count': longTerm,
      'rating': rating,
    },
  };
}
