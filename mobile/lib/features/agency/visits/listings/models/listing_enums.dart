enum ListingKind(final String key, final String label, final String unitLabel) {
  shortStay('short_stay', 'Séjour court', 'par nuit'),
  longTerm('long_term', 'Longue durée', 'par mois');

  static ListingKind parse(String value) {
    for (final kind in values) {
      if (kind.key == value) return kind;
    }
    throw FormatException('Type d’annonce inconnu : $value');
  }
}

enum ListingCategory(final String key, final String label) {
  studio('studio', 'Studio'),
  apartment('apartment', 'Appartement'),
  house('house', 'Maison'),
  shared('shared', 'Colocation');

  static ListingCategory parse(String value) {
    for (final category in values) {
      if (category.key == value) return category;
    }
    throw FormatException('Catégorie d’annonce inconnue : $value');
  }
}

enum ListingStatus(final String key, final String label) {
  draft('draft', 'Brouillon'),
  published('published', 'Publiée'),
  archived('archived', 'Archivée');

  static ListingStatus parse(String value) {
    for (final status in values) {
      if (status.key == value) return status;
    }
    throw FormatException('Statut d’annonce inconnu : $value');
  }
}

enum CancellationPolicy(
  final String key,
  final String label,
  final String hint,
) {
  flexible('flexible', 'Flexible', 'Annulation gratuite jusqu’à la veille'),
  moderate('moderate', 'Modérée', 'Annulation gratuite quelques jours avant'),
  strict('strict', 'Stricte', 'Remboursement limité');

  static CancellationPolicy parse(String value) {
    for (final policy in values) {
      if (policy.key == value) return policy;
    }
    throw FormatException('Politique d’annulation inconnue : $value');
  }
}

enum Amenity(final String key, final String label) {
  wifi('wifi', 'Wi-Fi'),
  kitchen('kitchen', 'Cuisine'),
  washer('washer', 'Lave-linge'),
  dishwasher('dishwasher', 'Lave-vaisselle'),
  airConditioning('air_conditioning', 'Climatisation'),
  heating('heating', 'Chauffage'),
  parking('parking', 'Parking'),
  elevator('elevator', 'Ascenseur'),
  balcony('balcony', 'Balcon'),
  terrace('terrace', 'Terrasse'),
  garden('garden', 'Jardin'),
  pool('pool', 'Piscine'),
  tv('tv', 'Télévision'),
  workspace('workspace', 'Espace de travail'),
  petsAllowed('pets_allowed', 'Animaux acceptés'),
  stepFreeAccess('step_free_access', 'Accès sans marche');

  static Amenity parse(String value) {
    for (final amenity in values) {
      if (amenity.key == value) return amenity;
    }
    throw FormatException('Équipement inconnu : $value');
  }
}

abstract final class MissingField() {
  static const _labels = {
    'title': 'le titre',
    'price_minor': 'le prix',
    'city_id': 'la ville',
    'capacity': 'la capacité d’accueil',
  };

  static String label(String key) => _labels[key] ?? key;

  static String sentence(List<String> keys) {
    final labels = [for (final key in keys) label(key)];
    return switch (labels.length) {
      0 => '',
      1 => labels.single,
      _ =>
        '${labels.sublist(0, labels.length - 1).join(', ')} et ${labels.last}',
    };
  }
}
