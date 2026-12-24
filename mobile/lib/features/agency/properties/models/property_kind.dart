import 'property.dart';

enum PropertyArt() {
  house,
  parking,
  garage,
  cellar,
  land,
}

enum PropertyKind(
  final String label,
  final String sub,
  final String hint,
  final PropertyArt art,
  final PropertyType siteType,
  final String? unitTypeKey,
) {
  apartment(
    'Appartement',
    'Lot dans un immeuble',
    'Un site de type immeuble est créé avec son premier lot ; ajoutez ensuite les autres lots.',
    PropertyArt.house,
    PropertyType.building,
    'apartment',
  ),
  studio(
    'Studio',
    'Lot résidentiel',
    'Un site de type immeuble est créé avec un lot résidentiel.',
    PropertyArt.house,
    PropertyType.building,
    'studio',
  ),
  house(
    'Maison',
    'Un seul lot',
    'Une maison ne porte qu’un seul lot : il est créé avec le site.',
    PropertyArt.house,
    PropertyType.house,
    'house',
  ),
  building(
    'Immeuble',
    'Plusieurs lots',
    'Le site est créé vide : vous créez ensuite les lots un par un ou en masse.',
    PropertyArt.house,
    PropertyType.building,
    null,
  ),
  complex(
    'Résidence',
    'Ensemble de bâtiments',
    'Un ensemble regroupe plusieurs bâtiments et leurs lots.',
    PropertyArt.house,
    PropertyType.complex,
    null,
  ),
  office(
    'Bureau',
    'Local professionnel',
    'Un lot professionnel : pas de chambres ni d’équipements d’habitation.',
    PropertyArt.house,
    PropertyType.building,
    'office',
  ),
  commercial(
    'Local commercial',
    'Boutique, magasin',
    'Un lot commercial : vitrine et accessibilité sont proposées à l’étape Plus.',
    PropertyArt.house,
    PropertyType.building,
    'commercial_premises',
  ),
  parking(
    'Parking',
    'Place de stationnement',
    'Un parking peut être rattaché en annexe d’un lot résidentiel.',
    PropertyArt.parking,
    PropertyType.building,
    'parking',
  ),
  garage(
    'Garage',
    'Box fermé',
    'Un garage peut être rattaché en annexe d’un lot résidentiel.',
    PropertyArt.garage,
    PropertyType.building,
    'garage',
  ),
  cellar(
    'Cave',
    'Stockage',
    'Une cave peut être rattachée en annexe d’un lot résidentiel.',
    PropertyArt.cellar,
    PropertyType.building,
    'cellar',
  ),
  land(
    'Terrain',
    'Non bâti',
    'Un terrain n’a ni pièces, ni équipements, ni charges.',
    PropertyArt.land,
    PropertyType.building,
    'land',
  );

  static PropertyKind forUnitType(String? key) {
    for (final kind in values) {
      if (key != null && kind.unitTypeKey == key) return kind;
    }
    return apartment;
  }

  static PropertyKind byName(String? name) {
    for (final kind in values) {
      if (kind.name == name) return kind;
    }
    return apartment;
  }

  bool get hasUnit => unitTypeKey != null;

  bool get hasRooms => switch (this) {
    apartment || studio || house => true,
    _ => false,
  };

  bool get hasFloor => this != land && hasUnit;
}
