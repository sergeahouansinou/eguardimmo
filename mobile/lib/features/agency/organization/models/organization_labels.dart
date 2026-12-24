class const TimezoneChoice(final String id, final String label) {}

abstract final class OrganizationLabels() {
  static const timezones = [
    TimezoneChoice('Europe/Paris', 'Paris (France)'),
    TimezoneChoice('Europe/Brussels', 'Bruxelles (Belgique)'),
    TimezoneChoice('Europe/Zurich', 'Zurich (Suisse)'),
    TimezoneChoice('America/Toronto', 'Montréal, Toronto (Canada)'),
    TimezoneChoice('America/Martinique', 'Martinique'),
    TimezoneChoice('America/Guadeloupe', 'Guadeloupe'),
    TimezoneChoice('Indian/Reunion', 'La Réunion'),
    TimezoneChoice('Africa/Porto-Novo', 'Porto-Novo (Bénin)'),
    TimezoneChoice('Africa/Lome', 'Lomé (Togo)'),
    TimezoneChoice('Africa/Abidjan', 'Abidjan (Côte d’Ivoire)'),
    TimezoneChoice('Africa/Dakar', 'Dakar (Sénégal)'),
    TimezoneChoice('Africa/Ouagadougou', 'Ouagadougou (Burkina Faso)'),
    TimezoneChoice('Africa/Bamako', 'Bamako (Mali)'),
    TimezoneChoice('Africa/Niamey', 'Niamey (Niger)'),
    TimezoneChoice('Africa/Douala', 'Douala (Cameroun)'),
    TimezoneChoice('Africa/Libreville', 'Libreville (Gabon)'),
    TimezoneChoice('Africa/Casablanca', 'Casablanca (Maroc)'),
    TimezoneChoice('UTC', 'UTC'),
  ];

  static const _countries = {
    'BJ': 'Bénin',
    'BE': 'Belgique',
    'BF': 'Burkina Faso',
    'CA': 'Canada',
    'CH': 'Suisse',
    'CI': 'Côte d’Ivoire',
    'CM': 'Cameroun',
    'FR': 'France',
    'GA': 'Gabon',
    'GP': 'Guadeloupe',
    'LU': 'Luxembourg',
    'MA': 'Maroc',
    'ML': 'Mali',
    'MQ': 'Martinique',
    'NE': 'Niger',
    'RE': 'La Réunion',
    'SN': 'Sénégal',
    'TG': 'Togo',
  };

  static const _currencies = {
    'EUR': 'Euro (€)',
    'XOF': 'Franc CFA (XOF)',
    'XAF': 'Franc CFA (XAF)',
    'CAD': 'Dollar canadien (CAD)',
    'CHF': 'Franc suisse (CHF)',
    'MAD': 'Dirham marocain (MAD)',
  };

  static String currency(String code) => _currencies[code] ?? code;

  static String country(String code) => _countries[code] ?? code;

  static String timezone(String id) {
    for (final choice in timezones) {
      if (choice.id == id) return choice.label;
    }
    return id;
  }
}
