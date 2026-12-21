/// Pièces et éléments proposés à la saisie ; tout autre libellé se tape.
abstract final class CaptureCatalog() {
  static const meterArea = 'Compteurs et clés';

  static const areas = [
    'Entrée',
    'Séjour',
    'Cuisine',
    'Chambre 1',
    'Chambre 2',
    'Salle de bains',
    'WC',
    'Couloir',
    'Balcon ou terrasse',
    'Cave ou garage',
    meterArea,
  ];

  static const _common = [
    'Murs',
    'Sol',
    'Plafond',
    'Fenêtres',
    'Porte',
    'Prises et interrupteurs',
  ];

  static const _specific = <String, List<String>>{
    'Cuisine': ['Évier', 'Plaques de cuisson', 'Hotte', 'Placards'],
    'Salle de bains': ['Lavabo', 'Douche ou baignoire', 'Robinetterie'],
    'WC': ['Cuvette', 'Chasse d’eau'],
    meterArea: [
      'Compteur électrique',
      'Compteur d’eau',
      'Compteur de gaz',
      'Clés remises',
    ],
  };

  static List<String> elementsFor(String area) =>
      area == meterArea ? _specific[area]! : [..._common, ...?_specific[area]];

  static bool hasMeter(String area, String element) =>
      area == meterArea && element.startsWith('Compteur');
}
