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
) {
  apartment(
    'Appartement',
    'Lot dans un immeuble',
    'Un site de type immeuble est créé avec son premier lot ; ajoutez ensuite les autres lots.',
    PropertyArt.house,
  ),
  studio(
    'Studio',
    'Lot résidentiel',
    'Un site de type immeuble est créé avec un lot résidentiel.',
    PropertyArt.house,
  ),
  house(
    'Maison',
    'Un seul lot',
    'Une maison ne porte qu’un seul lot : il est créé avec le site.',
    PropertyArt.house,
  ),
  building(
    'Immeuble',
    'Plusieurs lots',
    'Le site est créé vide : vous créez ensuite les lots un par un ou en masse.',
    PropertyArt.house,
  ),
  complex(
    'Résidence',
    'Ensemble de bâtiments',
    'Un ensemble regroupe plusieurs bâtiments et leurs lots.',
    PropertyArt.house,
  ),
  office(
    'Bureau',
    'Local professionnel',
    'Un lot professionnel : pas de chambres ni d’équipements d’habitation.',
    PropertyArt.house,
  ),
  commercial(
    'Local commercial',
    'Boutique, magasin',
    'Un lot commercial : vitrine et accessibilité sont proposées à l’étape Plus.',
    PropertyArt.house,
  ),
  parking(
    'Parking',
    'Place de stationnement',
    'Un parking peut être rattaché en annexe d’un lot résidentiel.',
    PropertyArt.parking,
  ),
  garage(
    'Garage',
    'Box fermé',
    'Un garage peut être rattaché en annexe d’un lot résidentiel.',
    PropertyArt.garage,
  ),
  cellar(
    'Cave',
    'Stockage',
    'Une cave peut être rattachée en annexe d’un lot résidentiel.',
    PropertyArt.cellar,
  ),
  land(
    'Terrain',
    'Non bâti',
    'Un terrain n’a ni pièces, ni équipements, ni charges.',
    PropertyArt.land,
  ),
}
