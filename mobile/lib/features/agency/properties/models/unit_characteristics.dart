enum UnitSense(final String key) {
  residential('residential'),
  parking('parking'),
  commercial('commercial'),
  storage('storage'),
  land('land');

  static UnitSense? of(String? key) {
    for (final sense in values) {
      if (sense.key == key) return sense;
    }
    return null;
  }
}

enum CharacteristicKind() {
  integer,
  boolean,
  text,
}

class const CharacteristicSpec({
  required final String key,
  required final String label,
  required final CharacteristicKind kind,
  final int min = 0,
  final int max = 0,
  final int maxLength = 0,
}) {}

abstract final class UnitCharacteristics() {
  static const _int = CharacteristicKind.integer;
  static const _bool = CharacteristicKind.boolean;
  static const _text = CharacteristicKind.text;

  static const _residential = [
    CharacteristicSpec(key: 'rooms', label: 'Pièces', kind: _int, max: 100),
    CharacteristicSpec(
      key: 'bedrooms',
      label: 'Chambres',
      kind: _int,
      max: 100,
    ),
    CharacteristicSpec(
      key: 'bathrooms',
      label: 'Salles de bain',
      kind: _int,
      max: 50,
    ),
    CharacteristicSpec(
      key: 'construction_year',
      label: 'Année de construction',
      kind: _int,
      min: 1000,
      max: 2200,
    ),
    CharacteristicSpec(key: 'has_elevator', label: 'Ascenseur', kind: _bool),
    CharacteristicSpec(key: 'has_balcony', label: 'Balcon', kind: _bool),
    CharacteristicSpec(
      key: 'building_floors',
      label: 'Nombre d’étages de l’immeuble',
      kind: _int,
      max: 200,
    ),
    CharacteristicSpec(
      key: 'heating_mode',
      label: 'Mode de chauffage',
      kind: _text,
      maxLength: 40,
    ),
    CharacteristicSpec(
      key: 'heating_energy',
      label: 'Énergie de chauffage',
      kind: _text,
      maxLength: 40,
    ),
  ];

  static const _parking = [
    CharacteristicSpec(
      key: 'spot_number',
      label: 'Numéro de place',
      kind: _text,
      maxLength: 20,
    ),
    CharacteristicSpec(key: 'covered', label: 'Couvert', kind: _bool),
    CharacteristicSpec(
      key: 'has_charging_point',
      label: 'Borne de recharge',
      kind: _bool,
    ),
  ];

  static const _commercial = [
    CharacteristicSpec(key: 'has_storefront', label: 'Vitrine', kind: _bool),
    CharacteristicSpec(
      key: 'accessible_reduced_mobility',
      label: 'Accessible aux personnes à mobilité réduite',
      kind: _bool,
    ),
  ];

  static const _storage = [
    CharacteristicSpec(key: 'lockable', label: 'Fermant à clé', kind: _bool),
  ];

  static const _land = [
    CharacteristicSpec(key: 'fenced', label: 'Clôturé', kind: _bool),
    CharacteristicSpec(key: 'buildable', label: 'Constructible', kind: _bool),
  ];

  static List<CharacteristicSpec> of(UnitSense? sense) => switch (sense) {
    UnitSense.residential => _residential,
    UnitSense.parking => _parking,
    UnitSense.commercial => _commercial,
    UnitSense.storage => _storage,
    UnitSense.land => _land,
    null => const [],
  };

  static List<(String label, String value)> readable(
    UnitSense? sense,
    Map<String, Object?> values,
  ) => [
    for (final spec in of(sense))
      if (_valueText(spec, values[spec.key]) case final text?)
        (spec.label, text),
  ];

  static String? _valueText(CharacteristicSpec spec, Object? value) => switch ((
    spec.kind,
    value,
  )) {
    (CharacteristicKind.boolean, final bool flag) => flag ? 'Oui' : 'Non',
    (CharacteristicKind.integer, final int number) => '$number',
    (CharacteristicKind.text, final String text) when text.isNotEmpty => text,
    _ => null,
  };
}
