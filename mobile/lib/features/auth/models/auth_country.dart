class const AuthCountry({
  required final String code,
  required final String name,
  required final String dialCode,
  required final String currency,
}) {}

abstract final class AuthCountries() {
  static const defaultCode = 'FR';
  static const _priority = ['FR', 'BE', 'LU', 'CA', 'BJ', 'CI', 'SN', 'TG'];

  static List<AuthCountry> get prioritized => [
    for (final code in _priority) all.firstWhere((c) => c.code == code),
    for (final country in all)
      if (!_priority.contains(country.code)) country,
  ];

  static const all = <AuthCountry>[
    AuthCountry(code: 'DZ', name: 'Algérie', dialCode: '+213', currency: 'DZD'),
    AuthCountry(code: 'BE', name: 'Belgique', dialCode: '+32', currency: 'EUR'),
    AuthCountry(code: 'BJ', name: 'Bénin', dialCode: '+229', currency: 'XOF'),
    AuthCountry(
      code: 'BF',
      name: 'Burkina Faso',
      dialCode: '+226',
      currency: 'XOF',
    ),
    AuthCountry(code: 'BI', name: 'Burundi', dialCode: '+257', currency: 'BIF'),
    AuthCountry(
      code: 'CM',
      name: 'Cameroun',
      dialCode: '+237',
      currency: 'XAF',
    ),
    AuthCountry(code: 'CA', name: 'Canada', dialCode: '+1', currency: 'CAD'),
    AuthCountry(
      code: 'CF',
      name: 'Centrafrique',
      dialCode: '+236',
      currency: 'XAF',
    ),
    AuthCountry(code: 'KM', name: 'Comores', dialCode: '+269', currency: 'KMF'),
    AuthCountry(
      code: 'CG',
      name: 'Congo - Brazzaville',
      dialCode: '+242',
      currency: 'XAF',
    ),
    AuthCountry(
      code: 'CD',
      name: 'Congo - Kinshasa',
      dialCode: '+243',
      currency: 'CDF',
    ),
    AuthCountry(
      code: 'CI',
      name: 'Côte d’Ivoire',
      dialCode: '+225',
      currency: 'XOF',
    ),
    AuthCountry(
      code: 'DJ',
      name: 'Djibouti',
      dialCode: '+253',
      currency: 'DJF',
    ),
    AuthCountry(code: 'FR', name: 'France', dialCode: '+33', currency: 'EUR'),
    AuthCountry(code: 'GA', name: 'Gabon', dialCode: '+241', currency: 'XAF'),
    AuthCountry(code: 'GN', name: 'Guinée', dialCode: '+224', currency: 'GNF'),
    AuthCountry(code: 'HT', name: 'Haïti', dialCode: '+509', currency: 'HTG'),
    AuthCountry(
      code: 'LU',
      name: 'Luxembourg',
      dialCode: '+352',
      currency: 'EUR',
    ),
    AuthCountry(
      code: 'MG',
      name: 'Madagascar',
      dialCode: '+261',
      currency: 'MGA',
    ),
    AuthCountry(code: 'ML', name: 'Mali', dialCode: '+223', currency: 'XOF'),
    AuthCountry(code: 'MC', name: 'Monaco', dialCode: '+377', currency: 'EUR'),
    AuthCountry(code: 'NE', name: 'Niger', dialCode: '+227', currency: 'XOF'),
    AuthCountry(code: 'RW', name: 'Rwanda', dialCode: '+250', currency: 'RWF'),
    AuthCountry(
      code: 'ST',
      name: 'Sao Tomé-et-Principe',
      dialCode: '+239',
      currency: 'STN',
    ),
    AuthCountry(code: 'SN', name: 'Sénégal', dialCode: '+221', currency: 'XOF'),
    AuthCountry(
      code: 'SC',
      name: 'Seychelles',
      dialCode: '+248',
      currency: 'SCR',
    ),
    AuthCountry(code: 'CH', name: 'Suisse', dialCode: '+41', currency: 'CHF'),
    AuthCountry(code: 'TD', name: 'Tchad', dialCode: '+235', currency: 'XAF'),
    AuthCountry(code: 'TG', name: 'Togo', dialCode: '+228', currency: 'XOF'),
    AuthCountry(code: 'TN', name: 'Tunisie', dialCode: '+216', currency: 'TND'),
    AuthCountry(code: 'VU', name: 'Vanuatu', dialCode: '+678', currency: 'VUV'),
  ];

  static AuthCountry byCode(String? code) => all.firstWhere(
    (country) => country.code == code,
    orElse: () => all.firstWhere((country) => country.code == defaultCode),
  );
}
