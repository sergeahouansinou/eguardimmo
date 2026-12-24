/// Champs de l'assistant qui portent une erreur en ligne.
enum ProField(final int step, final String? serverKey) {
  firstName(0, 'first_name'),
  lastName(0, 'last_name'),
  identity(0, 'identity_document'),
  photo(0, 'identity_photo'),
  name(1, 'name'),
  email(1, 'email'),
  sectorOther(1, 'sector_other'),
  siren(2, 'siren'),
  siret(2, 'siret'),
  phone(2, 'phone'),
  addressLine(2, 'address_line1'),
  postalCode(2, 'postal_code'),
  city(2, 'city'),
  logo(3, 'logo'),
  registration(3, 'registration_document'),
  card(3, 'professional_card_number'),
  terms(4, 'terms_accepted');

  static ProField? fromServerKey(String key) {
    for (final field in values) {
      if (field.serverKey == key) return field;
    }
    return null;
  }
}
