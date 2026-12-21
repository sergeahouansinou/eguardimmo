class const CountryEntry(final String code, final String name) {}

abstract final class CountryCatalog() {
  static const defaultCode = 'BJ';

  static const entries = [
    CountryEntry('BJ', 'Bénin'),
    CountryEntry('TG', 'Togo'),
    CountryEntry('CI', 'Côte d’Ivoire'),
    CountryEntry('SN', 'Sénégal'),
    CountryEntry('BF', 'Burkina Faso'),
    CountryEntry('ML', 'Mali'),
    CountryEntry('NE', 'Niger'),
    CountryEntry('GN', 'Guinée'),
    CountryEntry('GW', 'Guinée-Bissau'),
    CountryEntry('GM', 'Gambie'),
    CountryEntry('GH', 'Ghana'),
    CountryEntry('NG', 'Nigeria'),
    CountryEntry('LR', 'Liberia'),
    CountryEntry('SL', 'Sierra Leone'),
    CountryEntry('CV', 'Cap-Vert'),
    CountryEntry('MR', 'Mauritanie'),
    CountryEntry('CM', 'Cameroun'),
    CountryEntry('GA', 'Gabon'),
    CountryEntry('CG', 'Congo'),
    CountryEntry('CD', 'République démocratique du Congo'),
    CountryEntry('CF', 'République centrafricaine'),
    CountryEntry('TD', 'Tchad'),
    CountryEntry('GQ', 'Guinée équatoriale'),
    CountryEntry('ST', 'Sao Tomé-et-Principe'),
    CountryEntry('AO', 'Angola'),
    CountryEntry('BI', 'Burundi'),
    CountryEntry('RW', 'Rwanda'),
    CountryEntry('DJ', 'Djibouti'),
    CountryEntry('KM', 'Comores'),
    CountryEntry('MG', 'Madagascar'),
    CountryEntry('MU', 'Maurice'),
    CountryEntry('SC', 'Seychelles'),
    CountryEntry('MA', 'Maroc'),
    CountryEntry('DZ', 'Algérie'),
    CountryEntry('TN', 'Tunisie'),
    CountryEntry('EG', 'Égypte'),
    CountryEntry('FR', 'France'),
    CountryEntry('BE', 'Belgique'),
    CountryEntry('LU', 'Luxembourg'),
    CountryEntry('CH', 'Suisse'),
    CountryEntry('MC', 'Monaco'),
    CountryEntry('CA', 'Canada'),
    CountryEntry('DE', 'Allemagne'),
    CountryEntry('AT', 'Autriche'),
    CountryEntry('BG', 'Bulgarie'),
    CountryEntry('HR', 'Croatie'),
    CountryEntry('CY', 'Chypre'),
    CountryEntry('CZ', 'Tchéquie'),
    CountryEntry('DK', 'Danemark'),
    CountryEntry('EE', 'Estonie'),
    CountryEntry('ES', 'Espagne'),
    CountryEntry('FI', 'Finlande'),
    CountryEntry('GR', 'Grèce'),
    CountryEntry('HU', 'Hongrie'),
    CountryEntry('IE', 'Irlande'),
    CountryEntry('IT', 'Italie'),
    CountryEntry('LV', 'Lettonie'),
    CountryEntry('LT', 'Lituanie'),
    CountryEntry('MT', 'Malte'),
    CountryEntry('NL', 'Pays-Bas'),
    CountryEntry('PL', 'Pologne'),
    CountryEntry('PT', 'Portugal'),
    CountryEntry('RO', 'Roumanie'),
    CountryEntry('SK', 'Slovaquie'),
    CountryEntry('SI', 'Slovénie'),
    CountryEntry('SE', 'Suède'),
  ];

  static const _withoutPostalCode = {
    'BF', 'BI', 'BJ', 'CD', 'CF', 'CG', 'CI', 'CM', 'DJ', 'GA', //
    'GN', 'KM', 'ML', 'NE', 'RW', 'SC', 'ST', 'TD', 'TG', 'VU',
  };

  static bool postalCodeOptional(String code) =>
      _withoutPostalCode.contains(code);

  static bool known(String code) => entries.any((e) => e.code == code);

  static String nameOf(String code) {
    for (final entry in entries) {
      if (entry.code == code) return entry.name;
    }
    return code;
  }
}
